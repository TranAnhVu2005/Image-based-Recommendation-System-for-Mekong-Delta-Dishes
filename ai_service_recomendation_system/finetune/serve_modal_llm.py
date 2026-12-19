"""
Phục vụ model Qwen2.5-7B-Instruct Q4_K_M (.gguf) đã fine-tune trực tiếp trên Modal GPU.
Không cần tải 4.4 GB về máy hay cài Ollama; tự ngủ sau 5 phút không dùng để tiết kiệm credit.

Deploy từ thư mục `ai_service_recomendation_system/`:
    modal deploy finetune/serve_modal_llm.py

Sau khi deploy, copy URL `.../chat` vào `ai_service_recomendation_system/.env`:
    LLM_PROVIDER=qwen
    QWEN_API_URL=https://<workspace>--bep-que-qwen25-7b-serve-qwenllmserver-web.modal.run/chat
    QWEN_MODEL=bep-que-qwen25-7b-q4_k_m
"""

import os
import time
from pathlib import Path
from typing import Any, Dict, List, Optional

import modal

APP_NAME = "bep-que-qwen25-7b-serve"
DEFAULT_GPU = os.environ.get("MODAL_LLM_GPU", "T4")
DEFAULT_GGUF_REL = os.environ.get(
    "GGUF_RELATIVE_PATH",
    "qwen25-7b-bepque/gguf_gguf/Qwen2.5-7B-Instruct.Q4_K_M.gguf",
)
MODEL_DISPLAY_NAME = "bep-que-qwen25-7b-q4_k_m"
DEFAULT_SYSTEM_PROMPT = (
    "Bạn là đầu bếp tư vấn món ăn Việt Nam. "
    "Trả lời bằng tiếng Việt, dùng markdown có cấu trúc. "
    "Chỉ dùng công thức có trong ngữ cảnh hoặc dữ liệu đã biết; không bịa món."
)

app = modal.App(APP_NAME)
output_volume = modal.Volume.from_name("bep-que-qwen-lora", create_if_missing=False)

serve_image = (
    modal.Image.from_registry(
        "nvidia/cuda:12.4.1-runtime-ubuntu22.04",
        add_python="3.11",
    )
    .apt_install("libgomp1")
    .pip_install("fastapi>=0.115.0", "pydantic>=2.9.0")
    .pip_install(
        "llama-cpp-python",
        extra_index_url="https://abetlen.github.io/llama-cpp-python/whl/cu124",
        extra_options="--only-binary=llama-cpp-python",
    )
)


def _parse_flattened_prompt(prompt: str) -> List[Dict[str, str]]:
    """Tách chuỗi prompt phẳng từ `rag/llm_client.py` thành danh sách messages chuẩn."""
    text = (prompt or "").strip()
    if not text:
        return []

    markers = (
        "### Hướng dẫn hệ thống",
        "### Người dùng",
        "### Trợ lý",
        "### System",
        "### User",
        "### Assistant",
    )
    if not any(m in text for m in markers):
        return [{"role": "user", "content": text}]

    messages: List[Dict[str, str]] = []
    for raw_part in text.split("### "):
        part = raw_part.strip()
        if not part:
            continue
        if part.startswith("Hướng dẫn hệ thống") or part.startswith("System"):
            content = (
                part.replace("Hướng dẫn hệ thống", "", 1)
                .replace("System", "", 1)
                .strip()
            )
            messages.append({"role": "system", "content": content})
        elif part.startswith("Người dùng") or part.startswith("User"):
            content = (
                part.replace("Người dùng", "", 1).replace("User", "", 1).strip()
            )
            messages.append({"role": "user", "content": content})
        elif part.startswith("Trợ lý") or part.startswith("Assistant"):
            content = (
                part.replace("Trợ lý", "", 1).replace("Assistant", "", 1).strip()
            )
            messages.append({"role": "assistant", "content": content})
        elif messages:
            messages[-1]["content"] += "\n\n" + part
        else:
            messages.append({"role": "user", "content": part})
    return messages


def _resolve_gguf_path() -> Path:
    """Tìm file GGUF trong Modal Volume `/outputs`."""
    preferred = Path("/outputs") / DEFAULT_GGUF_REL
    if preferred.exists():
        return preferred

    search_root = Path("/outputs/qwen25-7b-bepque")
    candidates = sorted(search_root.rglob("*.gguf")) if search_root.exists() else []
    if not candidates:
        candidates = sorted(Path("/outputs").rglob("*.gguf"))
    if not candidates:
        raise FileNotFoundError(
            f"Không tìm thấy file .gguf trong Modal Volume 'bep-que-qwen-lora' "
            f"(đã kiểm tra {preferred})."
        )
    return candidates[0]


@app.cls(
    image=serve_image,
    gpu=DEFAULT_GPU,
    scaledown_window=300,
    timeout=300,
    volumes={"/outputs": output_volume},
)
class QwenLLMServer:
    """Container giữ model GGUF trên VRAM và phục vụ FastAPI `/health`, `/chat`."""

    @modal.enter()
    def load_model(self) -> None:
        from llama_cpp import Llama

        self.gguf_path = _resolve_gguf_path()
        print(f"[ServeLLM] Loading {self.gguf_path} onto {DEFAULT_GPU}...")
        self.llm = Llama(
            model_path=str(self.gguf_path),
            n_gpu_layers=-1,
            n_ctx=4096,
            verbose=False,
        )
        print("[ServeLLM] Model loaded successfully.")

    def _chat(
        self,
        messages: List[Dict[str, str]],
        temperature: float,
        max_new_tokens: int,
    ) -> Dict[str, Any]:
        if not any(m.get("role") == "system" for m in messages):
            messages = [{"role": "system", "content": DEFAULT_SYSTEM_PROMPT}, *messages]

        t0 = time.perf_counter()
        result = self.llm.create_chat_completion(
            messages=messages,
            temperature=max(0.0, min(float(temperature), 1.5)),
            max_tokens=max(64, min(int(max_new_tokens), 2048)),
        )
        elapsed_ms = round((time.perf_counter() - t0) * 1000, 1)
        reply = (result["choices"][0]["message"].get("content") or "").strip()
        return {
            "reply": reply,
            "latency_ms": elapsed_ms,
            "model": MODEL_DISPLAY_NAME,
        }

    @modal.asgi_app()
    def web(self):
        from fastapi import FastAPI, HTTPException, Request

        web_app = FastAPI(title="Bep Que Qwen2.5-7B Modal LLM")

        @web_app.get("/health")
        def health() -> Dict[str, Any]:
            return {
                "status": "ok",
                "model": MODEL_DISPLAY_NAME,
                "gpu": DEFAULT_GPU,
                "gguf": str(self.gguf_path),
            }

        @web_app.post("/chat")
        async def chat(request: Request) -> Dict[str, Any]:
            try:
                data = await request.json()
            except Exception as exc:
                raise HTTPException(
                    status_code=400, detail=f"Invalid JSON body: {exc}"
                ) from exc

            if not isinstance(data, dict):
                raise HTTPException(
                    status_code=400, detail="JSON body must be an object."
                )

            msgs: List[Dict[str, str]] = []
            raw_messages = data.get("messages")
            raw_message = data.get("message")
            if isinstance(raw_messages, list) and raw_messages:
                msgs = [
                    {
                        "role": str(m.get("role", "user")),
                        "content": str(m.get("content", "")),
                    }
                    for m in raw_messages
                    if isinstance(m, dict) and m.get("content")
                ]
            elif isinstance(raw_message, str) and raw_message.strip():
                msgs = _parse_flattened_prompt(raw_message)

            if not msgs:
                raise HTTPException(
                    status_code=400, detail="Missing 'message' or 'messages'."
                )

            temperature = float(data.get("temperature", 0.3))
            max_new_tokens = int(data.get("max_new_tokens", 1024))
            res = self._chat(
                msgs,
                temperature=temperature,
                max_new_tokens=max_new_tokens,
            )
            print(
                f"[ServeLLM] /chat OK ({res['latency_ms']}ms, {len(res['reply'])} chars)"
            )
            return res

        return web_app
