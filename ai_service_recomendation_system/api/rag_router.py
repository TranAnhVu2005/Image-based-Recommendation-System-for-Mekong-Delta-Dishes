"""
Router REST gợi ý công thức nấu ăn (`/api/rag/suggest`) dựa trên tập nguyên liệu đầu vào và danh sách công thức do Backend gửi lên.

RAG Recipe Suggestion API Router.
Endpoints:
- POST /api/v1/recipes/suggest
- POST /api/ai/recipe-suggest        (Spring Boot Backend integration)
- POST /internal/rag/recipe-suggest  (Internal alias)
"""

from __future__ import annotations

import logging

from fastapi import APIRouter, HTTPException, Request

from rag import RAGService, get_rag_service
from .schemas import RecipeSuggestRequest, RecipeSuggestResponse

logger = logging.getLogger(__name__)
router = APIRouter()


def _get_rag_service(request: Request) -> RAGService:
    service = getattr(request.app.state, "rag_service", None)
    return service if service is not None else get_rag_service()


@router.post("/api/v1/recipes/suggest", response_model=RecipeSuggestResponse, tags=["RAG Recipes"])
@router.post("/api/ai/recipe-suggest", response_model=RecipeSuggestResponse, tags=["Backend Integration"])
@router.post("/internal/rag/recipe-suggest", response_model=RecipeSuggestResponse, tags=["RAG Recipes"], include_in_schema=False)
async def suggest_recipes(request_data: RecipeSuggestRequest, request: Request):
    """
    Grounded RAG recipe suggestion.
    Honors dynamic MySQL `recipes` forwarded by Spring Boot Backend when provided,
    otherwise queries the curated 96-recipe Vietnamese FoodDatabase.
    """
    rag_service = _get_rag_service(request)
    try:
        dynamic_recipes = (
            [r.model_dump() for r in request_data.recipes]
            if request_data.recipes
            else None
        )
        return rag_service.suggest_recipe(
            user_ingredients=request_data.user_ingredients,
            preferences=request_data.preferences,
            top_k=request_data.top_k,
            query=request_data.query,
            recipes=dynamic_recipes,
        )
    except Exception as exc:
        logger.error("[RAG API] Error during recipe suggestion: %s", exc, exc_info=True)
        raise HTTPException(status_code=500, detail=f"Lỗi gợi ý công thức RAG: {exc}") from exc
