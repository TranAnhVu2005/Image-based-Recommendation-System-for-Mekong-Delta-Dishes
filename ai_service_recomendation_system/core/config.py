"""Cấu hình môi trường tập trung có kiểu dữ liệu rõ ràng cho Food AI Service (TSV2026-122)."""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, List, Optional

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")

VALID_LLM_PROVIDERS = ("gemini", "openai", "huggingface", "hf", "ollama", "qwen", "none")

# Ngưỡng tin cậy mặc định cho từng dòng mô hình khi người dùng không cấu hình DETECTION_CONFIDENCE.
DEFAULT_MODEL_CONFIDENCE: Dict[str, float] = {
    "rfdetr": 0.55,
    "rtdetr": 0.25,
}


def _clean_env(name: str, default: str = "") -> str:
    """Đọc biến môi trường và cắt khoảng trắng thừa ở hai đầu."""
    return os.getenv(name, default).strip()


def _parse_float(name: str, default: Optional[float]) -> Optional[float]:
    """Chuyển biến môi trường sang số thực an toàn; lỗi định dạng sẽ dùng giá trị mặc định."""
    raw = _clean_env(name)
    if not raw:
        return default
    try:
        return float(raw)
    except ValueError:
        return default


def _parse_int(name: str, default: int) -> int:
    """Chuyển biến môi trường sang số nguyên an toàn; lỗi định dạng sẽ dùng giá trị mặc định."""
    raw = _clean_env(name)
    if not raw:
        return default
    try:
        return int(raw)
    except ValueError:
        return default


def _parse_csv(name: str, default: List[str]) -> List[str]:
    """Tách chuỗi phân cách bằng dấu phẩy trong biến môi trường thành danh sách sạch."""
    raw = _clean_env(name)
    if not raw:
        return default
    items = [item.strip() for item in raw.split(",") if item.strip()]
    return items or default


@dataclass(frozen=True)
class LLMSettings:
    """Cấu hình nhà cung cấp LLM đã giải quyết (không bao giờ lộ API key khi xuất public_summary)."""

    provider: str
    model: str
    api_key: str = ""
    base_url: Optional[str] = None
    qwen_api_url: str = ""
    request_timeout_seconds: float = 60.0

    @property
    def is_configured(self) -> bool:
        if self.provider == "none":
            return False
        if self.provider in ("gemini", "openai", "huggingface"):
            return bool(self.api_key and not self.api_key.startswith(("your_", "hf_your_", "sk-your-")))
        if self.provider == "ollama":
            return bool(self.base_url)
        if self.provider == "qwen":
            return True
        return False

    def public_summary(self) -> Dict[str, object]:
        summary: Dict[str, object] = {
            "provider": self.provider,
            "model": self.model,
            "configured": self.is_configured,
        }
        if self.provider in ("gemini", "huggingface", "ollama") and self.base_url:
            summary["base_url"] = self.base_url
        elif self.provider == "qwen":
            summary["mode"] = "remote_http" if self.qwen_api_url else "local_gpu"
        return summary


@dataclass(frozen=True)
class AppSettings:
    """Application-wide settings loaded once and reloadable in tests."""

    service_name: str = "Food AI Service"
    version: str = "4.0.0"
    app_env: str = "development"
    port: int = 8000

    # Vision detector
    ingredient_model: str = "rfdetr"
    detection_confidence: Optional[float] = None
    rtdetr_model_path: str = ""
    rfdetr_model_path: str = ""
    max_image_bytes: int = 10 * 1024 * 1024  # 10 MB
    fail_on_missing_weights: bool = False

    # RAG & Database
    database_url: str = ""
    food_db_path: str = ""
    rag_top_k: int = 5

    # Chat & Extraction
    ingredient_extraction_mode: str = "hybrid"
    chatbot_temperature: float = 0.5
    chatbot_max_tokens: int = 2048
    chatbot_min_recipe_chars: int = 300

    # Security & CORS
    api_key: str = ""
    cors_origins: List[str] = field(default_factory=lambda: ["*"])

    # LLM
    llm: LLMSettings = field(default_factory=lambda: LLMSettings(provider="none", model="rule-based-rag"))

    def resolve_confidence(self, model_name: str, explicit: Optional[float] = None) -> float:
        if explicit is not None:
            return max(0.0, min(1.0, float(explicit)))
        if self.detection_confidence is not None:
            return max(0.0, min(1.0, self.detection_confidence))
        return DEFAULT_MODEL_CONFIDENCE.get(model_name.lower().strip(), 0.25)


def resolve_llm_provider() -> str:
    explicit = _clean_env("LLM_PROVIDER").lower()
    if explicit in VALID_LLM_PROVIDERS:
        return "huggingface" if explicit == "hf" else explicit

    if _clean_env("USE_OLLAMA", "false").lower() == "true":
        return "ollama"
    if _clean_env("QWEN_API_URL") or _clean_env("MODAL_CHAT_URL"):
        return "qwen"
    if _clean_env("GEMINI_API_KEY"):
        return "gemini"
    if _clean_env("OPENAI_API_KEY"):
        return "openai"
    if _clean_env("HUGGINGFACE_API_KEY") or _clean_env("HF_TOKEN"):
        return "huggingface"
    return "none"


def build_llm_settings() -> LLMSettings:
    provider = resolve_llm_provider()
    timeout = _parse_float("LLM_TIMEOUT_SECONDS", 60.0) or 60.0

    if provider == "gemini":
        base_url = _clean_env(
            "GEMINI_BASE_URL",
            "https://generativelanguage.googleapis.com/v1beta/openai/",
        ).rstrip("/") + "/"
        return LLMSettings(
            provider="gemini",
            model=_clean_env("GEMINI_MODEL", "gemini-2.5-flash"),
            api_key=_clean_env("GEMINI_API_KEY"),
            base_url=base_url,
            request_timeout_seconds=timeout,
        )

    if provider == "huggingface":
        base_url = _clean_env(
            "HUGGINGFACE_BASE_URL",
            "https://api-inference.huggingface.co/v1/",
        ).rstrip("/") + "/"
        return LLMSettings(
            provider="huggingface",
            model=_clean_env("HUGGINGFACE_MODEL", "Qwen/Qwen2.5-7B-Instruct"),
            api_key=_clean_env("HUGGINGFACE_API_KEY") or _clean_env("HF_TOKEN"),
            base_url=base_url,
            request_timeout_seconds=timeout,
        )

    if provider == "ollama":
        base_url = _clean_env("OLLAMA_BASE_URL", "http://localhost:11434/v1").rstrip("/") + "/"
        model = _clean_env("OLLAMA_CHAT_MODEL") or _clean_env("OLLAMA_RAG_MODEL", "qwen2.5")
        return LLMSettings(
            provider="ollama",
            model=model,
            api_key="ollama",
            base_url=base_url,
            request_timeout_seconds=timeout,
        )

    if provider == "qwen":
        url = (_clean_env("QWEN_API_URL") or _clean_env("MODAL_CHAT_URL")).rstrip("/")
        qwen_timeout = _parse_float("QWEN_REQUEST_TIMEOUT", 180.0) or 180.0
        return LLMSettings(
            provider="qwen",
            model=_clean_env("QWEN_MODEL", "Qwen/Qwen2.5-3B-Instruct"),
            qwen_api_url=url,
            request_timeout_seconds=qwen_timeout,
        )

    if provider == "openai":
        base_url = _clean_env("OPENAI_BASE_URL", "https://api.openai.com/v1/").rstrip("/") + "/"
        return LLMSettings(
            provider="openai",
            model=_clean_env("OPENAI_MODEL", "gpt-4o-mini"),
            api_key=_clean_env("OPENAI_API_KEY"),
            base_url=base_url,
            request_timeout_seconds=timeout,
        )

    return LLMSettings(
        provider="none",
        model="deterministic-rag",
        request_timeout_seconds=timeout,
    )


def _resolve_default_model() -> str:
    return _clean_env("INGREDIENT_MODEL").lower() or "rfdetr"


def load_settings() -> AppSettings:
    weights_dir = BASE_DIR / "models_weights"
    return AppSettings(
        app_env=_clean_env("APP_ENV", "development"),
        port=_parse_int("PORT", 8000),
        ingredient_model=_resolve_default_model(),
        detection_confidence=_parse_float("DETECTION_CONFIDENCE", None),
        rtdetr_model_path=_clean_env("RTDETR_MODEL_PATH", str(weights_dir / "rtdetr_best.pt")),
        rfdetr_model_path=_clean_env("RFDETR_MODEL_PATH", str(weights_dir / "rfdetr_best.pth")),
        max_image_bytes=_parse_int("MAX_IMAGE_BYTES", 10 * 1024 * 1024),
        fail_on_missing_weights=_clean_env("FAIL_ON_MISSING_WEIGHTS", "false").lower() == "true",
        database_url=_clean_env("DATABASE_URL"),
        food_db_path=_clean_env("FOOD_DB_PATH", str(BASE_DIR / "rag" / "data_book.json")),
        rag_top_k=max(1, min(20, _parse_int("RAG_TOP_K", 5))),
        ingredient_extraction_mode=_clean_env("INGREDIENT_EXTRACTION_MODE", "hybrid").lower(),
        chatbot_temperature=_parse_float("CHATBOT_TEMPERATURE", 0.5) or 0.5,
        chatbot_max_tokens=_parse_int("CHATBOT_MAX_TOKENS", 2048),
        chatbot_min_recipe_chars=_parse_int("CHATBOT_MIN_RECIPE_CHARS", 300),
        api_key=_clean_env("AI_API_KEY") or _clean_env("VISION_API_KEY"),
        cors_origins=_parse_csv("CORS_ALLOWED_ORIGINS", ["*"]),
        llm=build_llm_settings(),
    )


_settings: Optional[AppSettings] = None


def get_settings() -> AppSettings:
    global _settings
    if _settings is None:
        _settings = load_settings()
    return _settings


def reload_settings() -> AppSettings:
    global _settings
    _settings = load_settings()
    return _settings
