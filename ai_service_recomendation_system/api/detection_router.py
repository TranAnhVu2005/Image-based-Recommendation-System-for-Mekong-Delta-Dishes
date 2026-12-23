"""
Router REST xử lý upload ảnh nhận diện nguyên liệu (`/api/detect`, `/analyze-image`), trả về nhãn tiếng Việt, độ tin cậy, tọa độ bounding box và metadata thời gian suy luận.

Vision Ingredient Detection API Router.
Endpoints:
- GET  /api/v1/models
- POST /api/v1/ingredients/detect
- POST /api/v1/models/{model_name}/detect
- POST /api/ai/analyze-image  (Spring Boot Backend primary vision contract)
"""

from __future__ import annotations

import logging
from typing import Any, Dict, List, Optional

from fastapi import APIRouter, File, Form, HTTPException, Query, Request, UploadFile
from fastapi.responses import JSONResponse

from core.config import get_settings
from detectors import (
    DETECTOR_REGISTRY,
    BaseDetector,
    deduplicate_detections,
    get_detector,
    list_available_detectors,
)
from .schemas import DetectionResponse, ModelsInfoResponse

logger = logging.getLogger(__name__)
router = APIRouter()


def _get_active_detector(request: Request) -> BaseDetector:
    detector = getattr(request.app.state, "detector", None)
    if detector is None or not getattr(detector, "is_loaded", False):
        err = getattr(request.app.state, "detector_error", None)
        detail = (
            f"Active detector is unavailable: {err}"
            if err
            else "Active detector has not been initialized."
        )
        raise HTTPException(status_code=503, detail=detail)
    return detector


async def _read_and_validate_image(image: UploadFile) -> bytes:
    settings = get_settings()
    try:
        image_bytes = await image.read()
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Failed to read uploaded image: {exc}") from exc

    if not image_bytes:
        raise HTTPException(status_code=400, detail="Uploaded image is empty.")
    if len(image_bytes) > settings.max_image_bytes:
        raise HTTPException(
            status_code=413,
            detail=f"Image exceeds maximum allowed size ({settings.max_image_bytes // (1024 * 1024)} MB).",
        )
    return image_bytes


def _run_prediction(detector: BaseDetector, image_bytes: bytes, confidence: Optional[float]) -> Dict[str, Any]:
    conf = get_settings().resolve_confidence(detector.model_name, confidence)
    try:
        return detector.predict(image_bytes, conf_threshold=conf)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except Exception as exc:
        logger.error("Inference error on model '%s': %s", detector.model_name, exc, exc_info=True)
        raise HTTPException(status_code=500, detail=f"Inference failed: {exc}") from exc


@router.get("/api/v1/models", response_model=ModelsInfoResponse, tags=["Detectors"])
async def get_models_info(request: Request):
    """Return active detector state, default confidence, and available detectors."""
    settings = get_settings()
    active_det = getattr(request.app.state, "detector", None)
    active_name = active_det.model_name if active_det else settings.ingredient_model
    is_loaded = bool(active_det and active_det.is_loaded)
    return {
        "active_model": active_name,
        "available_models": list_available_detectors(),
        "loaded": is_loaded,
        "default_confidence": settings.resolve_confidence(active_name),
        "error": getattr(request.app.state, "detector_error", None),
    }


@router.post("/api/v1/ingredients/detect", response_model=DetectionResponse, tags=["Detectors"])
async def detect_ingredients(
    request: Request,
    image: UploadFile = File(..., description="Ảnh nguyên liệu (JPEG, PNG, WebP)"),
    confidence: Optional[float] = Query(None, ge=0.0, le=1.0),
):
    """Standard detection endpoint returning normalized bboxes, labels, latency, and image dimensions."""
    detector = _get_active_detector(request)
    image_bytes = await _read_and_validate_image(image)
    return _run_prediction(detector, image_bytes, confidence)


@router.post("/api/v1/models/{model_name}/detect", response_model=DetectionResponse, tags=["Detectors"])
async def detect_with_specific_model(
    request: Request,
    model_name: str,
    image: UploadFile = File(..., description="Ảnh nguyên liệu"),
    confidence: Optional[float] = Query(None, ge=0.0, le=1.0),
):
    """Run inference with a specific registered detector (`rfdetr`, `rtdetr`)."""
    model_key = model_name.lower().strip()
    available = list_available_detectors()
    if model_key not in DETECTOR_REGISTRY:
        raise HTTPException(
            status_code=400,
            detail=f"Unsupported detector: '{model_name}'. Available detectors: {', '.join(available)}",
        )

    active_det = getattr(request.app.state, "detector", None)
    if active_det is not None and active_det.model_name == model_key and active_det.is_loaded:
        detector = active_det
    else:
        try:
            detector = get_detector(model_key)
            if not detector.is_loaded:
                detector.load()
        except FileNotFoundError as exc:
            raise HTTPException(status_code=503, detail=str(exc)) from exc
        except Exception as exc:
            raise HTTPException(status_code=500, detail=f"Failed to load model '{model_name}': {exc}") from exc

    image_bytes = await _read_and_validate_image(image)
    return _run_prediction(detector, image_bytes, confidence)


@router.post("/api/ai/analyze-image", tags=["Backend Integration"])
async def analyze_image_for_backend(
    request: Request,
    image: UploadFile = File(...),
    recipe_chunks: Optional[str] = Form(default=None),
    confidence: Optional[float] = Query(None, ge=0.0, le=1.0),
):
    """
    Primary vision endpoint consumed by Spring Boot `AiServiceClient`.
    Returns deduplicated highest-confidence ingredients PLUS full raw detections,
    bounding boxes, model name, inference latency, and EXIF-normalized image dimensions.
    """
    detector = _get_active_detector(request)
    image_bytes = await _read_and_validate_image(image)
    pred = _run_prediction(detector, image_bytes, confidence)
    raw_detections = pred.get("detections", [])

    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "data": {
                "model": pred.get("model", detector.model_name),
                "inference_time_ms": pred.get("inference_time_ms", 0.0),
                "image_size": pred.get("image_size"),
                "ingredients": deduplicate_detections(raw_detections),
                "detections": raw_detections,
                "ai_suggestion": None,
            },
            "message": "Phân tích hình ảnh thành công!",
        },
    )
