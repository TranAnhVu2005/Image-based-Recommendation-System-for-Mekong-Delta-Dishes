"""
Giao diện trừu tượng (`BaseDetector`) chuẩn hóa đầu vào/đầu ra cho mọi bộ phát hiện nguyên liệu (RF-DETR, RT-DETR) theo kiến trúc plug-in.

Base interface for all Ingredient Detectors (Strategy Pattern).
Defines standard lifecycle: load, preprocess, predict_raw, postprocess, predict.
Guarantees uniform output schema across RF-DETR-Medium v5, RT-DETR, and extensions.
"""

from __future__ import annotations

import io
import time
from abc import ABC, abstractmethod
from typing import Any, Dict, List, Optional, Tuple, Union

import numpy as np
from PIL import Image, ImageOps, UnidentifiedImageError


def clamp_bbox(
    bbox: List[Union[int, float]],
    image_size: Tuple[int, int],
) -> Optional[List[int]]:
    """Clamp [x1, y1, x2, y2] to image boundaries and ensure positive box area."""
    if len(bbox) != 4:
        return None
    width, height = image_size
    x1 = max(0, min(width, int(round(float(bbox[0])))))
    y1 = max(0, min(height, int(round(float(bbox[1])))))
    x2 = max(0, min(width, int(round(float(bbox[2])))))
    y2 = max(0, min(height, int(round(float(bbox[3])))))
    if x2 <= x1 or y2 <= y1:
        return None
    return [x1, y1, x2, y2]


def deduplicate_detections(detections: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """
    Vision post-processing: keep the highest-confidence detection per canonical
    Vietnamese ingredient label, sorted by descending confidence.
    """
    best_by_name: Dict[str, Dict[str, Any]] = {}
    for det in detections:
        name = str(det.get("label") or "").strip()
        if not name:
            continue
        existing = best_by_name.get(name)
        if existing is None or float(det.get("confidence", 0.0)) > float(existing.get("confidence", 0.0)):
            best_by_name[name] = {
                "name": name,
                "label": name,
                "label_en": det.get("label_en"),
                "confidence": det.get("confidence"),
                "bbox": det.get("bbox"),
            }
    return sorted(best_by_name.values(), key=lambda x: float(x.get("confidence") or 0.0), reverse=True)


class BaseDetector(ABC):
    """Abstract base detector class. All ingredient detectors must inherit from this class."""

    default_confidence: float = 0.25

    def __init__(
        self,
        model_name: str,
        model_path: Optional[str] = None,
        device: Optional[str] = None,
    ):
        self.model_name = model_name
        self.model_path = model_path
        self.device = device
        self.model: Any = None
        self.is_loaded: bool = False

    @abstractmethod
    def load(self) -> None:
        """Load model weights into memory and target device (called once at startup)."""

    def preprocess(self, image_input: Union[bytes, Image.Image, np.ndarray]) -> Image.Image:
        """Decode and normalize input image to EXIF-oriented PIL RGB image."""
        if isinstance(image_input, bytes):
            if not image_input:
                raise ValueError("Image bytes are empty.")
            try:
                raw_img = Image.open(io.BytesIO(image_input))
                image = ImageOps.exif_transpose(raw_img).convert("RGB")
            except (UnidentifiedImageError, OSError) as exc:
                raise ValueError(f"Invalid or corrupted image file: {exc}") from exc
        elif isinstance(image_input, np.ndarray):
            if image_input.ndim == 3 and image_input.shape[2] == 3:
                # OpenCV BGR -> RGB without requiring cv2 import
                image = Image.fromarray(image_input[:, :, ::-1]).convert("RGB")
            else:
                image = Image.fromarray(image_input).convert("RGB")
        elif isinstance(image_input, Image.Image):
            image = ImageOps.exif_transpose(image_input).convert("RGB")
        else:
            raise ValueError(f"Unsupported image input type: {type(image_input)}")
        return image

    @abstractmethod
    def predict_raw(self, image: Image.Image, conf_threshold: float = 0.25) -> Any:
        """Execute raw model inference on the preprocessed RGB PIL image."""

    @abstractmethod
    def postprocess(
        self,
        raw_output: Any,
        image_size: Tuple[int, int],
        conf_threshold: float = 0.25,
    ) -> List[Dict[str, Any]]:
        """
        Convert raw predictions to standardized detections:
        [
            {
                "label": str,             # Canonical Vietnamese ingredient name
                "label_en": str,          # Raw English dataset label
                "confidence": float,      # Normalized [0.0, 1.0]
                "bbox": [x1, y1, x2, y2]  # Clamped integer pixel coordinates
            }
        ]
        """

    def predict(
        self,
        image_input: Union[bytes, Image.Image, np.ndarray],
        conf_threshold: Optional[float] = None,
    ) -> Dict[str, Any]:
        """End-to-end inference pipeline with latency timing and image dimension metadata."""
        if not self.is_loaded or self.model is None:
            self.load()

        effective_conf = self.default_confidence if conf_threshold is None else float(conf_threshold)

        start_time = time.perf_counter()
        image = self.preprocess(image_input)
        raw_output = self.predict_raw(image, conf_threshold=effective_conf)
        detections = self.postprocess(raw_output, image.size, conf_threshold=effective_conf)
        elapsed_ms = round((time.perf_counter() - start_time) * 1000, 2)

        return {
            "model": self.model_name,
            "detections": detections,
            "inference_time_ms": elapsed_ms,
            "image_size": {"width": image.size[0], "height": image.size[1]},
        }
