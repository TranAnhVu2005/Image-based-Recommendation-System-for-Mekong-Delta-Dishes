"""
Lớp dịch vụ tương thích gọi mô hình Qwen2.5-7B-Instruct (local hoặc remote Modal HTTP) phục vụ chatbot nấu ăn Opop.

Dịch vụ suy luận Qwen 2.5 trực tiếp trên GPU cục bộ (chỉ dùng khi chạy trên server CUDA / Modal).
Import `torch` và `transformers` theo kiểu lazy-load để máy chỉ có CPU không bị lỗi khi import module.
"""

from __future__ import annotations

import logging
import os
from threading import Thread
from typing import Any, Dict, Iterator, List, Optional

logger = logging.getLogger("QwenService")

_qwen_instance: Optional["QwenService"] = None


class QwenService:
    """Lazy-loaded local Qwen 2.5 causal LM via HuggingFace Transformers."""

    def __init__(self, model_id: Optional[str] = None):
        self.model_id = model_id or os.getenv("QWEN_MODEL", "Qwen/Qwen2.5-3B-Instruct")
        self.tokenizer: Any = None
        self.model: Any = None
        self.is_loaded: bool = False

    def load(self) -> None:
        if self.is_loaded:
            return

        import torch
        from transformers import AutoModelForCausalLM, AutoTokenizer

        device = "cuda" if torch.cuda.is_available() else "cpu"
        dtype = torch.float16 if device == "cuda" else torch.float32

        logger.info("Loading tokenizer & weights for '%s' onto %s (%s)...", self.model_id, device, dtype)
        self.tokenizer = AutoTokenizer.from_pretrained(self.model_id, trust_remote_code=True)
        self.model = AutoModelForCausalLM.from_pretrained(
            self.model_id,
            torch_dtype=dtype,
            device_map="auto" if device == "cuda" else None,
            trust_remote_code=True,
        )
        if device == "cpu":
            self.model = self.model.to(device)
        self.model.eval()
        self.is_loaded = True
        logger.info("Loaded '%s' successfully.", self.model_id)

    def generate(
        self,
        messages: List[Dict[str, str]],
        max_new_tokens: int = 1024,
        temperature: float = 0.5,
        top_p: float = 0.9,
    ) -> str:
        import torch

        if not self.is_loaded:
            self.load()

        text = self.tokenizer.apply_chat_template(
            messages, tokenize=False, add_generation_prompt=True
        )
        device = next(self.model.parameters()).device
        model_inputs = self.tokenizer([text], return_tensors="pt").to(device)

        do_sample = temperature > 0.05
        gen_kwargs: Dict[str, Any] = {
            "max_new_tokens": max_new_tokens,
            "pad_token_id": self.tokenizer.eos_token_id,
            "do_sample": do_sample,
        }
        if do_sample:
            gen_kwargs["temperature"] = temperature
            gen_kwargs["top_p"] = top_p

        with torch.no_grad():
            generated_ids = self.model.generate(**model_inputs, **gen_kwargs)

        input_len = model_inputs.input_ids.shape[1]
        output_ids = generated_ids[0][input_len:]
        return self.tokenizer.decode(output_ids, skip_special_tokens=True).strip()

    def generate_stream(
        self,
        messages: List[Dict[str, str]],
        max_new_tokens: int = 1024,
        temperature: float = 0.5,
        top_p: float = 0.9,
    ) -> Iterator[str]:
        from transformers import TextIteratorStreamer

        if not self.is_loaded:
            self.load()

        text = self.tokenizer.apply_chat_template(
            messages, tokenize=False, add_generation_prompt=True
        )
        device = next(self.model.parameters()).device
        model_inputs = self.tokenizer([text], return_tensors="pt").to(device)

        streamer = TextIteratorStreamer(
            self.tokenizer, skip_prompt=True, skip_special_tokens=True
        )
        do_sample = temperature > 0.05
        gen_kwargs: Dict[str, Any] = {
            **model_inputs,
            "max_new_tokens": max_new_tokens,
            "pad_token_id": self.tokenizer.eos_token_id,
            "do_sample": do_sample,
            "streamer": streamer,
        }
        if do_sample:
            gen_kwargs["temperature"] = temperature
            gen_kwargs["top_p"] = top_p

        thread = Thread(target=self.model.generate, kwargs=gen_kwargs, daemon=True)
        thread.start()
        try:
            for chunk in streamer:
                if chunk:
                    yield chunk
        finally:
            thread.join()


def get_qwen_service() -> QwenService:
    global _qwen_instance
    if _qwen_instance is None:
        _qwen_instance = QwenService()
    return _qwen_instance
