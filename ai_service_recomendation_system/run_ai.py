"""
Điểm khởi chạy FastAPI AI Service cục bộ (`uvicorn run_ai:app` trên cổng 8000): nạp model RF-DETR-Medium, cơ sở tri thức 96 món, client LLM Qwen và đăng ký 3 router (detection, rag, chat).

Food AI Service (TSV2026-122) — FastAPI Application Entrypoint.
Provides Vision Ingredient Detection (RF-DETR-Medium v5 / RT-DETR),
Grounded RAG Recipe Suggestion, and Pantry-Aware Conversational Cooking Assistant.
"""

from __future__ import annotations

import logging
import sys
from contextlib import asynccontextmanager

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
if hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from api import chat_router, detection_router, rag_router
from core.config import get_settings, reload_settings
from detectors import DETECTOR_REGISTRY, get_detector, list_available_detectors
from rag import get_chat_service, get_rag_service

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] [%(name)s]: %(message)s",
)
logger = logging.getLogger("FoodAIService")


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Initialize detector, RAG food database, and chat service once at startup."""
    settings = reload_settings()
    logger.info("========================================")
    logger.info(" STARTING FOOD AI SERVICE v%s", settings.version)
    logger.info("========================================")

    # 1. Vision Detector Initialization (graceful degradation if weights absent locally)
    app.state.detector = None
    app.state.detector_error = None
    model_name = settings.ingredient_model
    available = list_available_detectors()
    logger.info("Configured INGREDIENT_MODEL='%s' | Available=%s", model_name, available)

    if model_name not in DETECTOR_REGISTRY:
        err_msg = f"Unsupported detector: '{model_name}'. Available: {', '.join(available)}"
        app.state.detector_error = err_msg
        logger.error(err_msg)
        if settings.fail_on_missing_weights:
            raise RuntimeError(err_msg)
    else:
        try:
            detector = get_detector(model_name)
            detector.load()
            app.state.detector = detector
            logger.info("Active detector '%s' loaded successfully.", model_name)
        except Exception as exc:
            app.state.detector_error = str(exc)
            logger.warning(
                "Detector '%s' could not be loaded at startup (%s). "
                "RAG & Chat endpoints remain operational.",
                model_name,
                exc,
            )
            if settings.fail_on_missing_weights:
                raise RuntimeError(f"Detector loading failed: {exc}") from exc

    # 2. RAG Service & Chat Service Initialization
    rag_service = get_rag_service()
    chat_service = get_chat_service()
    app.state.rag_service = rag_service
    app.state.chat_service = chat_service
    logger.info(
        "RAG FoodDatabase loaded (%d recipes, source=%s) | LLM=%s",
        len(rag_service.food_db.get_all_recipes()),
        rag_service.food_db.data_source,
        rag_service.llm_client.public_summary(),
    )

    # 3. Optional local GPU Qwen pre-load when configured
    if settings.llm.provider == "qwen" and not settings.llm.qwen_api_url:
        try:
            from rag.qwen_service import get_qwen_service

            qwen_srv = get_qwen_service()
            qwen_srv.load()
            app.state.qwen_service = qwen_srv
        except Exception as exc:
            logger.warning("Could not pre-load local Qwen at startup: %s", exc)

    yield

    logger.info("Shutting down Food AI Service...")
    for attr in ("detector", "rag_service", "chat_service", "qwen_service"):
        if hasattr(app.state, attr):
            delattr(app.state, attr)


app = FastAPI(
    title="Food AI Service — Bếp Quê (TSV2026-122)",
    description=(
        "Modular AI Microservice for Vietnamese Ingredient Detection "
        "(RF-DETR-Medium v5 / RT-DETR), Grounded RAG Recipe Suggestion, "
        "and Pantry-Aware Culinary Chat."
    ),
    version=get_settings().version,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=get_settings().cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def optional_api_key_guard(request: Request, call_next):
    """Validate Bearer token or X-API-Key on /api/* endpoints ONLY when AI_API_KEY is configured."""
    expected_key = get_settings().api_key
    if expected_key and request.url.path.startswith("/api/"):
        auth_header = request.headers.get("authorization", "")
        bearer_token = auth_header[7:].strip() if auth_header.lower().startswith("bearer ") else ""
        header_key = request.headers.get("x-api-key", "").strip()
        if bearer_token != expected_key and header_key != expected_key:
            return JSONResponse(
                status_code=401,
                content={"success": False, "detail": "Unauthorized: invalid or missing API key"},
            )
    return await call_next(request)


app.include_router(detection_router)
app.include_router(rag_router)
app.include_router(chat_router)


@app.get("/health", tags=["Health"])
async def health_check():
    """Service health check reporting Vision detector, RAG corpus, and LLM status."""
    settings = get_settings()
    active_det = getattr(app.state, "detector", None)
    active_name = active_det.model_name if active_det else settings.ingredient_model
    is_loaded = bool(active_det and active_det.is_loaded)
    detector_error = getattr(app.state, "detector_error", None)

    rag_srv = getattr(app.state, "rag_service", None) or get_rag_service()
    recipes_count = len(rag_srv.food_db.get_all_recipes())

    return {
        "status": "healthy" if is_loaded else "degraded",
        "service": settings.service_name,
        "version": settings.version,
        "active_detector": active_name,
        "detector_loaded": is_loaded,
        "detector_error": detector_error,
        "available_detectors": list_available_detectors(),
        "rag_recipes_count": recipes_count,
        "rag_data_source": rag_srv.food_db.data_source,
        "llm": rag_srv.llm_client.public_summary(),
    }


if __name__ == "__main__":
    import uvicorn

    cfg = get_settings()
    uvicorn.run(
        "run_ai:app",
        host="0.0.0.0",
        port=cfg.port,
        reload=False,
        workers=1,
    )
