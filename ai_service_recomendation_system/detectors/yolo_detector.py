"""YOLO26 / Ultralytics Ingredient Detector."""

from __future__ import annotations

import logging
import os
from typing import Any, Dict, List, Optional, Tuple

from PIL import Image

from core.torch_utils import configure_trusted_torch
from .base import BaseDetector, clamp_bbox
from .mapping import translate_label
from .registry import register_detector

logger = logging.getLogger(__name__)


@register_detector("yolo26")
@register_detector("yolo")
class YOLO26Detector(BaseDetector):
    """Ultralytics YOLO detector for local plug-and-play & fast GPU ingredient detection."""

    default_confidence: float = 0.25

    def __init__(
        self,
        model_name: str = "yolo26",
        model_path: Optional[str] = None,
        device: Optional[str] = None,
    ):
        super().__init__(model_name, model_path, device)
        base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        candidates = [
            os.getenv("YOLO26_MODEL_PATH"),
            os.path.join(base_dir, "models_weights", "yolo_best.pt"),
            os.path.join(base_dir, "models_weights", "yolo26_best.pt"),
        ]
        if not self.model_path:
            self.model_path = next((p for p in candidates if p and os.path.exists(p)), None)
            if not self.model_path:
                self.model_path = os.path.join(base_dir, "models_weights", "yolo_best.pt")
        self.names: Dict[int, str] = {}

    def _resolve_device(self) -> str:
        if self.device:
            return self.device
        import torch

        return "cuda" if torch.cuda.is_available() else "cpu"

    def load(self) -> None:
        """Load YOLO weights using Ultralytics."""
        configure_trusted_torch()
        self.device = self._resolve_device()
        from ultralytics import YOLO

        if not self.model_path or not os.path.exists(self.model_path):
            raise FileNotFoundError(f"YOLO26 weight file not found at: {self.model_path}")

        logger.info("Loading YOLO26 model from %s onto %s...", self.model_path, self.device)
        self.model = YOLO(self.model_path)
        self.names = dict(getattr(self.model, "names", {}))
        self.is_loaded = True
        logger.info("YOLO26 loaded successfully with %d classes.", len(self.names))

    def predict_raw(self, image: Image.Image, conf_threshold: float = 0.25) -> Any:
        results = self.model(image, conf=conf_threshold, device=self.device, verbose=False)
        return results[0] if results else None

    def postprocess(
        self,
        raw_output: Any,
        image_size: Tuple[int, int],
        conf_threshold: float = 0.25,
    ) -> List[Dict[str, Any]]:
        detections: List[Dict[str, Any]] = []
        if raw_output is None or not hasattr(raw_output, "boxes") or raw_output.boxes is None:
            return detections

        boxes = raw_output.boxes
        for i in range(len(boxes)):
            conf = float(boxes.conf[i].item())
            if conf < conf_threshold:
                continue

            cls_id = int(boxes.cls[i].item())
            label_en = str(self.names.get(cls_id, str(cls_id)))
            label_vi = translate_label(label_en)

            bbox = clamp_bbox(boxes.xyxy[i].tolist(), image_size)
            if bbox is None:
                continue

            detections.append(
                {
                    "label": label_vi,
                    "label_en": label_en,
                    "confidence": round(max(0.0, min(1.0, conf)), 4),
                    "bbox": bbox,
                }
            )

        detections.sort(key=lambda d: d["confidence"], reverse=True)
        return detections
