"""
Bộ phát hiện chính của đề tài TSV2026-122: nạp trọng số `rfdetr_best.pth` (RF-DETR-Medium + Wise-IoU v3 + EMA Greedy Weight Soup, 32 lớp, ngưỡng mặc định 0.55) và trả về bbox chuẩn hóa.

RF-DETR-Medium v5 (WIoU-v3 + Validation-guided EMA Greedy Weight Soup) Detector.
Conforms strictly to `docs/08_AI_MODEL_SPEC.md` (TSV2026-122):
- Library: rfdetr==1.11.2, 640x640 input, 32 classes (id 1..32), 0% inference overhead.
- Default operating confidence threshold: 0.55.
"""

from __future__ import annotations

import inspect
import logging
import os
from typing import Any, Dict, List, Optional, Tuple

from PIL import Image

from core.torch_utils import configure_trusted_torch
from .base import BaseDetector, clamp_bbox
from .mapping import INGREDIENT_CLASSES_EN, translate_label
from .registry import register_detector

logger = logging.getLogger(__name__)


@register_detector("rfdetr")
class RFDETRDetector(BaseDetector):
    """RF-DETR-Medium v5 Detector for the 32 Vietnamese Food Ingredients."""

    default_confidence: float = 0.55

    def __init__(
        self,
        model_name: str = "rfdetr",
        model_path: Optional[str] = None,
        device: Optional[str] = None,
    ):
        super().__init__(model_name, model_path, device)
        if not self.model_path:
            base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
            self.model_path = os.getenv(
                "RFDETR_MODEL_PATH",
                os.path.join(base_dir, "models_weights", "rfdetr_best.pth"),
            )
        self.class_names: Any = list(INGREDIENT_CLASSES_EN)
        self.rf_model: Any = None

    def _resolve_device(self) -> str:
        if self.device:
            return self.device
        import torch

        return "cuda" if torch.cuda.is_available() else "cpu"

    def _resolve_class_label(self, cls_id: int) -> str:
        """Resolve class index safely for both 0-based lists and 1-based COCO/RF-DETR dicts."""
        if isinstance(self.class_names, dict):
            if cls_id in self.class_names:
                return str(self.class_names[cls_id])
            if str(cls_id) in self.class_names:
                return str(self.class_names[str(cls_id)])
            # Fallback if dict is 1-based while cls_id is 0-based or vice versa
            if (cls_id + 1) in self.class_names:
                return str(self.class_names[cls_id + 1])
            if (cls_id - 1) in self.class_names:
                return str(self.class_names[cls_id - 1])
        elif isinstance(self.class_names, (list, tuple)):
            if 0 <= cls_id < len(self.class_names):
                return str(self.class_names[cls_id])
            # COCO 1-based ids (1..32) mapped to 0..31 list
            if 1 <= cls_id <= len(self.class_names):
                return str(self.class_names[cls_id - 1])
        return str(cls_id)

    def load(self) -> None:
        """Load RF-DETR-Medium v5 checkpoint (`best_soup.pth` / `rfdetr_best.pth`)."""
        import torch

        configure_trusted_torch()
        self.device = self._resolve_device()

        if not self.model_path or not os.path.exists(self.model_path):
            raise FileNotFoundError(
                f"RF-DETR weight file not found at: {self.model_path}. "
                "Place rfdetr_best.pth in models_weights/ or set RFDETR_MODEL_PATH."
            )

        logger.info("Loading RF-DETR-Medium weights from %s onto %s...", self.model_path, self.device)

        ckpt = torch.load(self.model_path, map_location=self.device, weights_only=False)
        if isinstance(ckpt, dict):
            args_obj = ckpt.get("args")
            if isinstance(ckpt.get("class_names"), (list, dict)):
                self.class_names = ckpt["class_names"]
            elif isinstance(args_obj, dict) and args_obj.get("class_names"):
                self.class_names = args_obj["class_names"]
            elif args_obj is not None and getattr(args_obj, "class_names", None):
                self.class_names = getattr(args_obj, "class_names")

        try:
            from rfdetr import RFDETRMedium

            loaded_via_from_ckpt = False
            if hasattr(RFDETRMedium, "from_checkpoint"):
                sig = inspect.signature(RFDETRMedium.from_checkpoint)
                try:
                    if "device" in sig.parameters:
                        self.rf_model = RFDETRMedium.from_checkpoint(self.model_path, device=self.device)
                    else:
                        self.rf_model = RFDETRMedium.from_checkpoint(self.model_path)
                    loaded_via_from_ckpt = True
                except Exception as ckpt_exc:
                    if "cuda" in str(ckpt_exc).lower() and self.device == "cpu":
                        logger.warning(
                            "from_checkpoint hit CUDA device on CPU (%s); falling back to RFDETRMedium(device='cpu').",
                            ckpt_exc,
                        )
                    else:
                        raise

            if not loaded_via_from_ckpt:
                self.rf_model = RFDETRMedium(
                    pretrain_weights=self.model_path,
                    device=self.device,
                )

            # Ensure underlying torch model lives on target device (e.g. CPU when checkpoint saved from CUDA)
            inner_model = getattr(self.rf_model, "model", None)
            nested_model = getattr(inner_model, "model", None) if inner_model is not None else None
            if nested_model is not None and hasattr(nested_model, "to"):
                nested_model.to(self.device)
            elif inner_model is not None and hasattr(inner_model, "to"):
                inner_model.to(self.device)
            if hasattr(self.rf_model, "device"):
                try:
                    self.rf_model.device = self.device
                except Exception:
                    pass

            # Extract class names from loaded rfdetr model if exposed
            model_names = getattr(self.rf_model, "class_names", None)
            if isinstance(model_names, (list, dict)) and len(model_names) > 0:
                self.class_names = model_names

            self.model = self.rf_model
            self.is_loaded = True
            logger.info("RF-DETR-Medium loaded successfully (%d classes).", len(self.class_names))
            return
        except ImportError as exc:
            raise RuntimeError(
                "Thư viện 'rfdetr==1.11.2' chưa được cài đặt trong môi trường này. "
                "Vui lòng cài đặt `pip install rfdetr==1.11.2`."
            ) from exc
        except Exception as exc:
            raise RuntimeError(f"Failed to load RF-DETR checkpoint '{self.model_path}': {exc}") from exc

    def predict_raw(self, image: Image.Image, conf_threshold: float = 0.55) -> Any:
        """Execute RF-DETR inference using the proper `threshold=` signature."""
        if self.rf_model is None or not hasattr(self.rf_model, "predict"):
            raise RuntimeError("RF-DETR model is not loaded.")

        sig = inspect.signature(self.rf_model.predict)
        if "threshold" in sig.parameters:
            return self.rf_model.predict(image, threshold=conf_threshold)
        if "conf_threshold" in sig.parameters:
            return self.rf_model.predict(image, conf_threshold=conf_threshold)
        return self.rf_model.predict(image)

    def postprocess(
        self,
        raw_output: Any,
        image_size: Tuple[int, int],
        conf_threshold: float = 0.55,
    ) -> List[Dict[str, Any]]:
        """Normalize supervision.Detections or dict predictions to unified schema."""
        detections: List[Dict[str, Any]] = []
        if raw_output is None:
            return detections

        if hasattr(raw_output, "xyxy") and hasattr(raw_output, "confidence"):
            xyxy_arr = raw_output.xyxy
            conf_arr = raw_output.confidence
            class_ids = getattr(raw_output, "class_id", None)

            for i in range(len(xyxy_arr)):
                conf = float(conf_arr[i])
                if conf < conf_threshold:
                    continue

                cls_id = int(class_ids[i]) if class_ids is not None and i < len(class_ids) else 0
                label_en = self._resolve_class_label(cls_id)
                label_vi = translate_label(label_en)

                coords = xyxy_arr[i].tolist() if hasattr(xyxy_arr[i], "tolist") else list(xyxy_arr[i])
                bbox = clamp_bbox(coords, image_size)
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
        elif isinstance(raw_output, dict) and isinstance(raw_output.get("detections"), list):
            for item in raw_output["detections"]:
                conf = float(item.get("confidence", 0.0))
                if conf < conf_threshold:
                    continue
                bbox = clamp_bbox(item.get("bbox", []), image_size)
                if bbox is None:
                    continue
                label_en = str(item.get("label_en") or item.get("label") or "")
                detections.append(
                    {
                        "label": translate_label(label_en),
                        "label_en": label_en,
                        "confidence": round(max(0.0, min(1.0, conf)), 4),
                        "bbox": bbox,
                    }
                )

        detections.sort(key=lambda d: d["confidence"], reverse=True)
        return detections
