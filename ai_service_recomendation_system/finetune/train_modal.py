"""
Huấn luyện QLoRA cho Qwen2.5-7B-Instruct trên Modal GPU (TSV2026-122 — Bếp Quê).

Chạy từ thư mục `ai_service_recomendation_system/`:
    modal run finetune/train_modal.py
    modal run finetune/train_modal.py --epochs 3 --quant q4_k_m

Tùy biến GPU qua biến môi trường (mặc định A10G 24GB):
    $env:MODAL_TRAIN_GPU="A10G"; modal run finetune/train_modal.py
"""

from __future__ import annotations

import json
import os
from pathlib import Path

import modal

APP_NAME = "bep-que-qwen25-7b-finetune"
BASE_MODEL = "unsloth/Qwen2.5-7B-Instruct-bnb-4bit"
DEFAULT_GPU = os.environ.get("MODAL_TRAIN_GPU", "A10G")

app = modal.App(APP_NAME)

hf_cache_volume = modal.Volume.from_name("food-ai-hf-cache", create_if_missing=True)
output_volume = modal.Volume.from_name("bep-que-qwen-lora", create_if_missing=True)

train_image = (
    modal.Image.debian_slim(python_version="3.11")
    .apt_install("git", "build-essential", "cmake", "curl", "libcurl4-openssl-dev")
    .pip_install(
        "unsloth",
        "trl>=0.12.0",
        "datasets",
        "accelerate",
        "bitsandbytes",
        "matplotlib",
        "huggingface_hub",
    )
)


@app.function(
    image=train_image,
    gpu=DEFAULT_GPU,
    timeout=7200,
    volumes={
        "/root/.cache/huggingface": hf_cache_volume,
        "/outputs": output_volume,
    },
)
def train_qwen25_7b_lora(
    dataset_json: str,
    run_name: str = "qwen25-7b-bepque",
    epochs: int = 3,
    lr: float = 2e-4,
    quant: str = "q4_k_m",
    skip_gguf: bool = False,
) -> dict:
    """Train QLoRA trên tập SFT Bếp Quê, lưu adapter, biểu đồ loss và xuất GGUF."""
    import inspect
    import shutil

    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from datasets import Dataset
    from unsloth import FastLanguageModel, is_bfloat16_supported
    from unsloth.chat_templates import get_chat_template

    try:
        from trl import SFTConfig, SFTTrainer
    except ImportError:
        from transformers import TrainingArguments as SFTConfig
        from trl import SFTTrainer

    run_dir = Path("/outputs") / run_name
    lora_dir = run_dir / "lora_adapter"
    gguf_dir = run_dir / "gguf"
    run_dir.mkdir(parents=True, exist_ok=True)

    raw_samples = json.loads(dataset_json)
    print(f"[Train] Nạp {len(raw_samples)} mẫu từ dataset | GPU={DEFAULT_GPU} | Model={BASE_MODEL}")

    max_seq_length = 2048
    model, tokenizer = FastLanguageModel.from_pretrained(
        model_name=BASE_MODEL,
        max_seq_length=max_seq_length,
        dtype=None,
        load_in_4bit=True,
    )

    model = FastLanguageModel.get_peft_model(
        model,
        r=16,
        target_modules=[
            "q_proj",
            "k_proj",
            "v_proj",
            "o_proj",
            "gate_proj",
            "up_proj",
            "down_proj",
        ],
        lora_alpha=16,
        lora_dropout=0,
        bias="none",
        use_gradient_checkpointing="unsloth",
        random_state=42,
    )

    tokenizer = get_chat_template(tokenizer, chat_template="qwen-2.5")

    def format_prompts(examples: dict) -> dict:
        texts = [
            tokenizer.apply_chat_template(
                convo, tokenize=False, add_generation_prompt=False
            )
            for convo in examples["messages"]
        ]
        return {"text": texts}

    dataset = Dataset.from_list([{"messages": s["messages"]} for s in raw_samples])
    dataset = dataset.map(format_prompts, batched=True, remove_columns=["messages"])
    split = dataset.train_test_split(test_size=0.05, seed=42)
    train_ds = split["train"]
    eval_ds = split["test"]
    print(f"[Train] Train={len(train_ds)} mẫu | Eval={len(eval_ds)} mẫu")

    # Tương thích các phiên bản TRL / Transformers khác nhau
    use_bf16 = is_bfloat16_supported()
    cfg_params = set(inspect.signature(SFTConfig.__init__).parameters.keys())
    cfg_kwargs: dict = {
        "output_dir": str(run_dir / "checkpoints"),
        "per_device_train_batch_size": 2,
        "per_device_eval_batch_size": 2,
        "gradient_accumulation_steps": 4,
        "num_train_epochs": epochs,
        "learning_rate": lr,
        "warmup_ratio": 0.05,
        "lr_scheduler_type": "cosine",
        "optim": "adamw_8bit",
        "weight_decay": 0.01,
        "logging_steps": 10,
        "eval_steps": 50,
        "save_strategy": "no",
        "bf16": use_bf16,
        "fp16": not use_bf16,
        "seed": 42,
        "report_to": "none",
    }
    if "eval_strategy" in cfg_params:
        cfg_kwargs["eval_strategy"] = "steps"
    elif "evaluation_strategy" in cfg_params:
        cfg_kwargs["evaluation_strategy"] = "steps"
    if "dataset_text_field" in cfg_params:
        cfg_kwargs["dataset_text_field"] = "text"
    if "max_length" in cfg_params:
        cfg_kwargs["max_length"] = max_seq_length
    elif "max_seq_length" in cfg_params:
        cfg_kwargs["max_seq_length"] = max_seq_length
    if "packing" in cfg_params:
        cfg_kwargs["packing"] = False

    trainer_params = set(inspect.signature(SFTTrainer.__init__).parameters.keys())
    trainer_kwargs: dict = {
        "model": model,
        "train_dataset": train_ds,
        "eval_dataset": eval_ds,
        "args": SFTConfig(**cfg_kwargs),
    }
    if "processing_class" in trainer_params:
        trainer_kwargs["processing_class"] = tokenizer
    elif "tokenizer" in trainer_params:
        trainer_kwargs["tokenizer"] = tokenizer
    if "dataset_text_field" in trainer_params and "dataset_text_field" not in cfg_kwargs:
        trainer_kwargs["dataset_text_field"] = "text"
    if (
        "max_seq_length" in trainer_params
        and "max_seq_length" not in cfg_kwargs
        and "max_length" not in cfg_kwargs
    ):
        trainer_kwargs["max_seq_length"] = max_seq_length

    trainer = SFTTrainer(**trainer_kwargs)
    train_result = trainer.train()

    # Lưu LoRA adapter
    lora_dir.mkdir(parents=True, exist_ok=True)
    model.save_pretrained(str(lora_dir))
    tokenizer.save_pretrained(str(lora_dir))
    print(f"[Train] Đã lưu LoRA adapter tại {lora_dir}")

    # Trích xuất log loss và vẽ biểu đồ phục vụ báo cáo NCKH
    history = trainer.state.log_history
    train_steps, train_losses = [], []
    eval_steps, eval_losses = [], []
    for entry in history:
        if "loss" in entry and "step" in entry:
            train_steps.append(entry["step"])
            train_losses.append(entry["loss"])
        if "eval_loss" in entry and "step" in entry:
            eval_steps.append(entry["step"])
            eval_losses.append(entry["eval_loss"])

    plt.figure(figsize=(9, 5))
    if train_steps:
        plt.plot(train_steps, train_losses, label="Train Loss", linewidth=2)
    if eval_steps:
        plt.plot(eval_steps, eval_losses, label="Eval Loss", linewidth=2, marker="o")
    plt.title(f"Qwen2.5-7B-Instruct QLoRA Training Loss ({run_name})")
    plt.xlabel("Step")
    plt.ylabel("Loss")
    plt.grid(True, alpha=0.3)
    plt.legend()
    plt.tight_layout()
    loss_plot_path = run_dir / "training_loss.png"
    plt.savefig(loss_plot_path, dpi=150)
    plt.close()

    metrics = {
        "base_model": BASE_MODEL,
        "run_name": run_name,
        "epochs": epochs,
        "learning_rate": lr,
        "train_samples": len(train_ds),
        "eval_samples": len(eval_ds),
        "train_loss_final": train_result.training_loss,
        "eval_loss_final": eval_losses[-1] if eval_losses else None,
        "train_history": list(zip(train_steps, train_losses)),
        "eval_history": list(zip(eval_steps, eval_losses)),
    }
    (run_dir / "training_metrics.json").write_text(
        json.dumps(metrics, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    # Kiểm thử nhanh 2 câu mẫu sau khi train
    FastLanguageModel.for_inference(model)
    test_prompts = [
        "Nhà có cá lóc, me và cà chua thì nấu món gì ngon?",
        "Cách nấu phở bò Hà Nội chi tiết từng bước.",
    ]
    sample_outputs = []
    system_msg = (
        "Bạn là đầu bếp tư vấn món ăn Việt Nam. "
        "Trả lời bằng tiếng Việt, dùng markdown có cấu trúc. "
        "Chỉ dùng công thức có trong ngữ cảnh hoặc dữ liệu đã biết; không bịa món."
    )
    for q in test_prompts:
        msgs = [
            {"role": "system", "content": system_msg},
            {"role": "user", "content": q},
        ]
        inputs = tokenizer.apply_chat_template(
            msgs, tokenize=True, add_generation_prompt=True, return_tensors="pt"
        ).to("cuda")
        out_ids = model.generate(input_ids=inputs, max_new_tokens=256, temperature=0.3)
        gen_text = tokenizer.decode(out_ids[0][inputs.shape[1] :], skip_special_tokens=True)
        print(f"\n--- TEST: {q} ---\n{gen_text}\n")
        sample_outputs.append({"question": q, "answer": gen_text})

    (run_dir / "sample_eval.json").write_text(
        json.dumps(sample_outputs, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    gguf_filename = None
    if not skip_gguf:
        gguf_dir.mkdir(parents=True, exist_ok=True)
        print(f"[Export] Đang xuất GGUF ({quant}) vào {gguf_dir}...")
        model.save_pretrained_gguf(
            str(gguf_dir),
            tokenizer,
            quantization_method=quant,
        )
        gguf_files = sorted(gguf_dir.glob("*.gguf"))
        if gguf_files:
            target_gguf = gguf_dir / f"bep-que-qwen25-7b-{quant}.gguf"
            if gguf_files[0] != target_gguf:
                shutil.move(str(gguf_files[0]), str(target_gguf))
            gguf_filename = str(target_gguf)
            print(f"[Export] Hoàn tất GGUF: {gguf_filename}")

    hf_cache_volume.commit()
    output_volume.commit()

    return {
        "run_name": run_name,
        "train_loss_final": metrics["train_loss_final"],
        "eval_loss_final": metrics["eval_loss_final"],
        "lora_dir": f"{run_name}/lora_adapter",
        "loss_plot": f"{run_name}/training_loss.png",
        "gguf_file": f"{run_name}/gguf/bep-que-qwen25-7b-{quant}.gguf" if gguf_filename else None,
    }


@app.local_entrypoint()
def main(
    dataset: str = "",
    run_name: str = "qwen25-7b-bepque",
    epochs: int = 3,
    lr: float = 2e-4,
    quant: str = "q4_k_m",
    skip_gguf: bool = False,
):
    """Đẩy dataset SFT lên Modal GPU để train Qwen2.5-7B-Instruct QLoRA."""
    default_dataset = Path(__file__).resolve().parent / "data" / "nckh_sft_train.json"
    dataset_path = Path(dataset) if dataset else default_dataset

    if not dataset_path.exists():
        raise FileNotFoundError(
            f"Không tìm thấy dataset tại {dataset_path}. "
            "Hãy chạy: py -3.13 finetune/generate_dataset.py --stats"
        )

    dataset_json = dataset_path.read_text(encoding="utf-8")
    print(f"Đang gửi {dataset_path} lên Modal GPU ({DEFAULT_GPU})...")
    result = train_qwen25_7b_lora.remote(
        dataset_json=dataset_json,
        run_name=run_name,
        epochs=epochs,
        lr=lr,
        quant=quant,
        skip_gguf=skip_gguf,
    )

    print("\n================ HOÀN TẤT FINE-TUNE ================")
    print(json.dumps(result, ensure_ascii=False, indent=2))
    print("\nCác lệnh tải kết quả về máy Windows (chạy trong ai_service_recomendation_system/):")
    print(f"  modal volume get bep-que-qwen-lora {result['loss_plot']} finetune/training_loss.png")
    if result.get("gguf_file"):
        print(
            f"  modal volume get bep-que-qwen-lora {result['gguf_file']} "
            f"models_weights/bep-que-qwen25-7b-{quant}.gguf"
        )
        print("  ollama create bep-que-lora -f Modelfile")
