"""
Factory/Registry quản lý và khởi tạo các bộ phát hiện nguyên liệu theo tên cấu hình `INGREDIENT_MODEL`.

Detector Registry & Factory (Strategy + Registry Pattern).
Dynamically registers and instantiates ingredient detectors (`rfdetr`, `rtdetr`, ...).
"""

from __future__ import annotations

import logging
from typing import Dict, List, Optional, Type

from core.config import get_settings
from .base import BaseDetector

logger = logging.getLogger(__name__)

DETECTOR_REGISTRY: Dict[str, Type[BaseDetector]] = {}


def register_detector(name: str):
    """Decorator to register a detector class under a normalized string key."""

    def decorator(cls: Type[BaseDetector]):
        key = name.lower().strip()
        if key in DETECTOR_REGISTRY and DETECTOR_REGISTRY[key] is not cls:
            logger.warning("Overwriting detector registration for key: '%s'", key)
        DETECTOR_REGISTRY[key] = cls
        return cls

    return decorator


def list_available_detectors() -> List[str]:
    """Return sorted list of all registered detector keys."""
    _ensure_detectors_loaded()
    return sorted(DETECTOR_REGISTRY.keys())


def get_detector(name: Optional[str] = None, **kwargs) -> BaseDetector:
    """Instantiate a registered detector by name (defaults to `get_settings().ingredient_model`)."""
    _ensure_detectors_loaded()

    resolved_name = (name or get_settings().ingredient_model or "rfdetr").lower().strip()
    if resolved_name not in DETECTOR_REGISTRY:
        available = ", ".join(list_available_detectors())
        raise ValueError(
            f"Unsupported detector: '{resolved_name}'. Available detectors: {available}"
        )

    detector_cls = DETECTOR_REGISTRY[resolved_name]
    return detector_cls(model_name=resolved_name, **kwargs)


def _ensure_detectors_loaded() -> None:
    """Import built-in detector modules once so their @register_detector decorators run."""
    for mod in ("rfdetr_detector", "rtdetr_detector"):
        try:
            __import__(f"detectors.{mod}", fromlist=["*"])
        except ImportError as exc:
            logger.debug("Optional detector module '%s' import skipped: %s", mod, exc)
