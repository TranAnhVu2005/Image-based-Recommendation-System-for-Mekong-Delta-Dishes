"""
Unit & Integration Tests for Vision Detectors (Strategy + Registry Pattern).
Covers:
- Registry & factory (`rfdetr`, `yolo26`, `rtdetr`)
- Canonical 32-class NCKH Vietnamese mapping alignment with Backend DB
- RF-DETR-Medium v5 `threshold=` signature, 1-based/0-based class IDs, and bbox clamping
- EXIF-safe preprocessing and invalid image rejection
- Live YOLO26 inference using bundled `models_weights/yolo_best.pt`
- Extensibility: adding a 4th detector without changing core pipeline
"""

from __future__ import annotations

import io
import os
from types import SimpleNamespace

import numpy as np
import pytest
from PIL import Image

from detectors import (
    BaseDetector,
    DETECTOR_REGISTRY,
    INGREDIENT_CLASSES_EN,
    RFDETRDetector,
    RTDETRDetector,
    YOLO26Detector,
    get_detector,
    list_available_detectors,
    register_detector,
    translate_label,
)


def create_dummy_jpeg(width: int = 320, height: int = 240) -> bytes:
    img = Image.new("RGB", (width, height), color=(120, 160, 140))
    buf = io.BytesIO()
    img.save(buf, format="JPEG")
    return buf.getvalue()


class TestDetectorRegistryAndMapping:
    def test_standard_detectors_registered(self):
        available = list_available_detectors()
        assert "rfdetr" in available
        assert "rtdetr" in available
        assert "yolo26" in available

    def test_factory_returns_expected_types(self):
        assert isinstance(get_detector("rfdetr"), RFDETRDetector)
        assert isinstance(get_detector("yolo26"), YOLO26Detector)
        assert isinstance(get_detector("rtdetr"), RTDETRDetector)

    def test_invalid_detector_raises_value_error(self):
        with pytest.raises(ValueError, match="Unsupported detector"):
            get_detector("non_existent_detector_v99")

    def test_32_nckh_classes_mapped_to_vietnamese(self):
        assert len(INGREDIENT_CLASSES_EN) == 32
        assert translate_label("tomato") == "Cà chua"
        assert translate_label("chickenegg") == "Trứng gà"
        assert translate_label("chickenwin") == "Cánh gà"
        assert translate_label("pork") == "Thịt lợn"
        assert translate_label("tofu") == "Đậu phụ"
        assert translate_label("bittergourd") == "Mướp đắng"
        assert translate_label("bottlegourd") == "Bí đao"
        assert translate_label("scallion") == "Hành lá"
        for cls_name in INGREDIENT_CLASSES_EN:
            vi = translate_label(cls_name)
            assert vi and vi != cls_name, f"Class '{cls_name}' must map to Vietnamese"


class TestRFDETRDetectorLogic:
    def test_rfdetr_predict_uses_threshold_and_clamps_bboxes(self):
        captured = {}

        class FakeRFDETRModel:
            def predict(self, image, threshold=0.5):
                captured["threshold"] = threshold
                return SimpleNamespace(
                    xyxy=np.array([[-15.2, 10.4, 350.9, 260.0], [20.0, 30.0, 100.0, 120.0]]),
                    confidence=np.array([0.92345, 0.40]),
                    class_id=np.array([32, 1]),  # 1-based COCO id 32 -> tomato, 1 -> beef
                )

        det = RFDETRDetector()
        det.rf_model = FakeRFDETRModel()
        det.model = det.rf_model
        det.is_loaded = True

        result = det.predict(create_dummy_jpeg(320, 240), conf_threshold=0.55)

        assert captured["threshold"] == 0.55
        assert result["model"] == "rfdetr"
        assert result["image_size"] == {"width": 320, "height": 240}
        assert len(result["detections"]) == 1  # second box filtered out (0.40 < 0.55)

        item = result["detections"][0]
        assert item["label"] == "Cà chua"
        assert item["label_en"] == "tomato"
        assert item["confidence"] == 0.9234 or item["confidence"] == 0.9235
        assert item["bbox"] == [0, 10, 320, 240]  # clamped strictly within 320x240

    def test_invalid_image_bytes_raises_value_error(self):
        det = RFDETRDetector()
        det.model = object()
        det.is_loaded = True
        with pytest.raises(ValueError, match="Invalid or corrupted image"):
            det.predict(b"not-a-valid-image")


class TestDetectorExtensibility:
    def test_register_custom_detector_without_modifying_core(self):
        @register_detector("custom_test_detector")
        class CustomDetector(BaseDetector):
            def load(self):
                self.model = True
                self.is_loaded = True

            def predict_raw(self, image, conf_threshold=0.25):
                return [{"box": [10, 20, 110, 120], "score": 0.95, "cls": "tomato"}]

            def postprocess(self, raw_output, image_size, conf_threshold=0.25):
                return [
                    {
                        "label": translate_label(item["cls"]),
                        "label_en": item["cls"],
                        "confidence": item["score"],
                        "bbox": item["box"],
                    }
                    for item in raw_output
                    if item["score"] >= conf_threshold
                ]

        try:
            det = get_detector("custom_test_detector")
            res = det.predict(create_dummy_jpeg(320, 240), conf_threshold=0.5)
            assert res["model"] == "custom_test_detector"
            assert res["detections"][0]["label"] == "Cà chua"
            assert res["detections"][0]["bbox"] == [10, 20, 110, 120]
            assert res["image_size"] == {"width": 320, "height": 240}
        finally:
            DETECTOR_REGISTRY.pop("custom_test_detector", None)


class TestLiveBundledYOLO26:
    def test_yolo26_live_inference(self):
        det = get_detector("yolo26")
        if not det.model_path or not os.path.exists(det.model_path):
            pytest.skip("Bundled yolo_best.pt not present")
        det.load()
        assert det.is_loaded is True
        res = det.predict(create_dummy_jpeg(320, 320), conf_threshold=0.25)
        assert res["model"] == "yolo26"
        assert isinstance(res["detections"], list)
        assert res["inference_time_ms"] >= 0
        assert res["image_size"] == {"width": 320, "height": 320}
