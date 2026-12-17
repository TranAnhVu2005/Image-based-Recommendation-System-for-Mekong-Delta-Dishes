"""
FastAPI HTTP Contract & Integration Tests for Food AI Service (TSV2026-122).
Verifies every endpoint consumed by Spring Boot Backend and direct clients.
"""

from __future__ import annotations

import io
import os
from typing import Any, Dict, List

import pytest
from fastapi.testclient import TestClient
from PIL import Image

from core.config import reload_settings
from detectors import BaseDetector
from run_ai import app


def make_jpeg_bytes(width: int = 320, height: int = 240) -> io.BytesIO:
    img = Image.new("RGB", (width, height), color=(110, 155, 125))
    buf = io.BytesIO()
    img.save(buf, format="JPEG")
    buf.seek(0)
    return buf


class StubDetector(BaseDetector):
    """Deterministic detector returning duplicate tomato boxes to verify max-conf deduplication."""

    def load(self) -> None:
        self.model = "stub"
        self.is_loaded = True

    def predict_raw(self, image: Image.Image, conf_threshold: float = 0.25) -> Any:
        return [
            {"label": "Cà chua", "label_en": "tomato", "confidence": 0.94, "bbox": [10, 20, 150, 180]},
            {"label": "Cà chua", "label_en": "tomato", "confidence": 0.62, "bbox": [160, 40, 260, 160]},
            {"label": "Trứng gà", "label_en": "chickenegg", "confidence": 0.88, "bbox": [200, 100, 300, 220]},
        ]

    def postprocess(self, raw_output: Any, image_size, conf_threshold: float = 0.25) -> List[Dict[str, Any]]:
        return [d for d in raw_output if d["confidence"] >= conf_threshold]


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as test_client:
        stub = StubDetector("rfdetr")
        stub.load()
        app.state.detector = stub
        app.state.detector_error = None
        yield test_client


class TestHealthAndModelsAPI:
    def test_health_endpoint(self, client: TestClient):
        resp = client.get("/health")
        assert resp.status_code == 200
        data = resp.json()
        assert data["status"] == "healthy"
        assert data["active_detector"] == "rfdetr"
        assert data["detector_loaded"] is True
        assert data["rag_recipes_count"] == 96
        assert "rfdetr" in data["available_detectors"]
        assert "yolo26" in data["available_detectors"]
        assert "llm" in data
        assert "api_key" not in data["llm"]

    def test_models_info_endpoint(self, client: TestClient):
        resp = client.get("/api/v1/models")
        assert resp.status_code == 200
        data = resp.json()
        assert data["active_model"] == "rfdetr"
        assert data["loaded"] is True
        assert data["default_confidence"] == 0.55


class TestVisionDetectionAPI:
    def test_standard_detection_returns_bbox_and_image_size(self, client: TestClient):
        resp = client.post(
            "/api/v1/ingredients/detect",
            files={"image": ("fridge.jpg", make_jpeg_bytes(320, 240), "image/jpeg")},
            params={"confidence": 0.5},
        )
        assert resp.status_code == 200
        data = resp.json()
        assert data["model"] == "rfdetr"
        assert data["image_size"] == {"width": 320, "height": 240}
        assert len(data["detections"]) == 3
        assert data["detections"][0]["label"] == "Cà chua"
        assert data["detections"][0]["bbox"] == [10, 20, 150, 180]

    def test_backend_analyze_image_deduplicates_max_confidence_and_keeps_metadata(self, client: TestClient):
        resp = client.post(
            "/api/ai/analyze-image",
            files={"image": ("fridge.jpg", make_jpeg_bytes(320, 240), "image/jpeg")},
        )
        assert resp.status_code == 200
        body = resp.json()
        assert body["success"] is True
        data = body["data"]
        assert data["model"] == "rfdetr"
        assert data["image_size"] == {"width": 320, "height": 240}
        assert isinstance(data["inference_time_ms"], (int, float))
        assert len(data["detections"]) == 3
        # Deduplicated ingredients must keep the higher-confidence tomato (0.94, NOT 0.62)
        ing_by_name = {item["name"]: item for item in data["ingredients"]}
        assert set(ing_by_name.keys()) == {"Cà chua", "Trứng gà"}
        assert ing_by_name["Cà chua"]["confidence"] == 0.94
        assert ing_by_name["Cà chua"]["label_en"] == "tomato"
        assert ing_by_name["Cà chua"]["bbox"] == [10, 20, 150, 180]

    def test_empty_and_corrupted_images_return_400(self, client: TestClient):
        r_empty = client.post(
            "/api/v1/ingredients/detect",
            files={"image": ("empty.jpg", io.BytesIO(b""), "image/jpeg")},
        )
        assert r_empty.status_code == 400

        r_bad = client.post(
            "/api/ai/analyze-image",
            files={"image": ("bad.jpg", io.BytesIO(b"not-jpeg-data"), "image/jpeg")},
        )
        assert r_bad.status_code == 400

    def test_unsupported_model_returns_400(self, client: TestClient):
        resp = client.post(
            "/api/v1/models/unknown_model/detect",
            files={"image": ("test.jpg", make_jpeg_bytes(), "image/jpeg")},
        )
        assert resp.status_code == 400
        assert "Unsupported detector" in resp.json()["detail"]


class TestRagAndChatAPI:
    def test_rag_suggest_with_dynamic_backend_recipes(self, client: TestClient):
        payload = {
            "user_ingredients": ["Cà chua", "Trứng gà"],
            "recipes": [
                {
                    "id": "be-recipe-42",
                    "name": "Canh mây cà chua",
                    "description": "Món canh truyền thống",
                    "image_url": "http://127.0.0.1:5000/static/images/canh_may_ca_chua.jpg",
                    "cook_time_minutes": 15,
                    "difficulty": "easy",
                    "servings": 4,
                    "ingredients": [
                        {"name": "Cà chua", "quantity": "2", "unit": "quả"},
                        {"name": "Trứng gà", "quantity": "2", "unit": "quả"},
                    ],
                    "steps": "Bước 1: Xào cà chua.\nBước 2: Đánh trứng cho vào nồi.",
                }
            ],
            "top_k": 3,
        }
        resp = client.post("/api/ai/recipe-suggest", json=payload)
        assert resp.status_code == 200
        data = resp.json()
        assert data["recipe_id"] == "be-recipe-42"
        assert data["best_recipe"] == "Canh mây cà chua"
        assert data["image_url"] == "http://127.0.0.1:5000/static/images/canh_may_ca_chua.jpg"

    def test_chat_session_lifecycle_and_sse_stream(self, client: TestClient):
        create_res = client.post("/api/ai/chat/sessions", json={"id": "sess-api-1", "title": "Bếp Quê"})
        assert create_res.status_code == 200
        assert create_res.json()["data"]["id"] == "sess-api-1"

        msg_res = client.post(
            "/api/ai/chat/sessions/sess-api-1/messages",
            json={
                "message": "Tôi có trứng gà và cà chua, nấu gì?",
                "user_pantry": ["Trứng gà", "Cà chua"],
            },
        )
        assert msg_res.status_code == 200
        body = msg_res.json()
        assert body["success"] is True
        assert body["data"]["assistant_message"]["content"]
        assert len(body["data"]["suggested_recipes"]) >= 1

        with client.stream(
            "POST",
            "/api/ai/chat/sessions/sess-api-1/messages/stream",
            json={"message": "Gợi ý thêm món thịt bò"},
        ) as stream_resp:
            assert stream_resp.status_code == 200
            assert "text/event-stream" in stream_resp.headers["content-type"]
            lines = [line for line in stream_resp.iter_lines() if line]
            assert any("[DONE]" in line for line in lines)

        del_res = client.delete("/api/ai/chat/sessions/sess-api-1")
        assert del_res.status_code == 200

    def test_optional_api_key_middleware(self, client: TestClient):
        prev = os.environ.get("AI_API_KEY", "")
        try:
            os.environ["AI_API_KEY"] = "secret-nckh-key"
            reload_settings()

            # /health stays public
            assert client.get("/health").status_code == 200
            # /api/* requires valid Bearer or X-API-Key
            assert client.get("/api/v1/models").status_code == 401
            assert (
                client.get("/api/v1/models", headers={"Authorization": "Bearer secret-nckh-key"}).status_code
                == 200
            )
            assert (
                client.get("/api/v1/models", headers={"X-API-Key": "secret-nckh-key"}).status_code
                == 200
            )
        finally:
            os.environ["AI_API_KEY"] = prev
            reload_settings()
