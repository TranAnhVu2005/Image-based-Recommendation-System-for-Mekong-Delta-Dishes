"""
Cấu hình deploy AI Service (RF-DETR-Medium + RAG + Chat) lên nền tảng serverless GPU Modal Cloud.

Cấu hình triển khai Serverless GPU trên Modal cho Food AI Service (TSV2026-122).
Hỗ trợ chạy:
- RF-DETR-Medium v5 (`models_weights/rfdetr_best.pth` hoặc `best_soup.pth` gắn qua Modal Volume) / RT-DETR
- Qwen 2.5 cục bộ trên GPU / Gemini / HuggingFace / RAG nội bộ offline

Các lệnh thường dùng:
- Dev server tự reload: `modal serve modal_app.py`
- Chạy smoke test GPU:  `modal run modal_app.py`
- Deploy production:    `modal deploy modal_app.py`
"""

from __future__ import annotations

import os
from pathlib import Path
import modal

APP_NAME = os.environ.get("MODAL_APP_NAME", "food-ai-service")
app = modal.App(APP_NAME)

ROOT = Path(__file__).resolve().parent
HAS_ENV_FILE = (ROOT / ".env").exists()

image = (
    modal.Image.debian_slim(python_version="3.11")
    .apt_install("libgl1-mesa-glx", "libglib2.0-0")
    .pip_install(
        "torch==2.6.0",
        "torchvision==0.21.0",
        "rfdetr==1.11.2",
        "fastapi>=0.115.0",
        "uvicorn>=0.30.0",
        "python-multipart>=0.0.9",
        "pydantic>=2.9.0",
        "python-dotenv>=1.0.0",
        "pillow>=10.4.0",
        "httpx>=0.27.0",
        "transformers>=4.45.0",
        "accelerate>=0.30.0",
    )
    .add_local_dir("core", remote_path="/root/food-ai-service/core")
    .add_local_dir("detectors", remote_path="/root/food-ai-service/detectors")
    .add_local_dir("rag", remote_path="/root/food-ai-service/rag")
    .add_local_dir("api", remote_path="/root/food-ai-service/api")
    .add_local_dir("models_weights", remote_path="/root/food-ai-service/models_weights")
    .add_local_file("run_ai.py", remote_path="/root/food-ai-service/run_ai.py")
)

if HAS_ENV_FILE:
    image = image.add_local_file(".env", remote_path="/root/food-ai-service/.env")

hf_cache_volume = modal.Volume.from_name("food-ai-hf-cache", create_if_missing=True)
checkpoint_volume_name = os.environ.get("MODAL_CHECKPOINT_VOLUME", "").strip()

volumes = {"/root/.cache/huggingface": hf_cache_volume}
if checkpoint_volume_name:
    volumes["/vol"] = modal.Volume.from_name(checkpoint_volume_name, create_if_missing=False)

gpu_spec = os.environ.get("MODAL_GPU", "T4")
selected_gpu = gpu_spec if gpu_spec and gpu_spec != "None" else None
scaledown_window = int(os.environ.get("MODAL_SCALEDOWN_WINDOW", "900"))
timeout_seconds = int(os.environ.get("MODAL_TIMEOUT", "600"))


@app.function(
    image=image,
    gpu=selected_gpu,
    timeout=timeout_seconds,
    scaledown_window=scaledown_window,
    volumes=volumes,
)
@modal.asgi_app()
def fastapi_app():
    import sys

    os.environ.setdefault("INGREDIENT_MODEL", "rfdetr")
    sys.path.insert(0, "/root/food-ai-service")
    os.chdir("/root/food-ai-service")

    from dotenv import load_dotenv

    env_path = "/root/food-ai-service/.env"
    if os.path.exists(env_path):
        load_dotenv(env_path)

    # Auto-select RF-DETR-Medium v5 soup checkpoint if mounted at /vol
    soup_path = "/vol/checkpoints/rfdetr_v5_wiou_matcher_s7/best_soup.pth"
    if os.path.exists(soup_path) and not os.getenv("RFDETR_MODEL_PATH"):
        os.environ["INGREDIENT_MODEL"] = "rfdetr"
        os.environ["RFDETR_MODEL_PATH"] = soup_path
        os.environ.setdefault("DETECTION_CONFIDENCE", "0.55")

    from run_ai import app as web_app

    return web_app


@app.function(
    image=image,
    gpu=selected_gpu,
    timeout=timeout_seconds,
    volumes=volumes,
)
def test_inference():
    import sys

    os.environ.setdefault("INGREDIENT_MODEL", "rfdetr")
    sys.path.insert(0, "/root/food-ai-service")
    os.chdir("/root/food-ai-service")

    from core.config import get_settings
    from detectors import get_detector
    from rag import get_rag_service

    cfg = get_settings()
    det = get_detector(cfg.ingredient_model)
    det.load()

    rag = get_rag_service()
    rag_res = rag.suggest_recipe(["Thịt bò", "Hành tây"], top_k=2)

    return {
        "status": "success",
        "detector": det.model_name,
        "recipes_in_db": len(rag.food_db.get_all_recipes()),
        "sample_suggestion": rag_res.get("best_recipe"),
        "recipe_id": rag_res.get("recipe_id"),
        "llm": rag.llm_client.public_summary(),
    }


@app.local_entrypoint()
def main():
    print("\n" + "=" * 65)
    print(" TESTING FOOD AI SERVICE ON MODAL GPU (TSV2026-122)")
    print("=" * 65)
    result = test_inference.remote()
    print(f" Detector   : {result['detector'].upper()}")
    print(f" RAG Corpus : {result['recipes_in_db']} Vietnamese recipes")
    print(f" LLM Config : {result['llm']}")
    print(f" Sample Dish: {result.get('sample_suggestion')} ({result.get('recipe_id')})")
    print("=" * 65)
