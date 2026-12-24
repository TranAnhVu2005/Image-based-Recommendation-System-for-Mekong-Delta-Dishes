"""Định nghĩa toàn bộ schema request/response (Pydantic v2) dùng chung cho Food AI Service."""

from __future__ import annotations

from typing import Any, Dict, List, Optional
from pydantic import BaseModel, Field


# ============== DETECTION SCHEMAS ==============


class ImageSize(BaseModel):
    width: int = Field(..., ge=1)
    height: int = Field(..., ge=1)


class DetectionItem(BaseModel):
    label: str = Field(..., description="Tên nguyên liệu tiếng Việt chuẩn hóa")
    label_en: Optional[str] = Field(None, description="Tên nguyên liệu tiếng Anh gốc")
    confidence: float = Field(..., ge=0.0, le=1.0, description="Độ tự tin [0.0, 1.0]")
    bbox: List[int] = Field(..., min_length=4, max_length=4, description="[x1, y1, x2, y2]")


class DetectionResponse(BaseModel):
    model: str = Field(..., description="Tên detector đã thực hiện nhận diện")
    detections: List[DetectionItem] = Field(default_factory=list)
    inference_time_ms: float = Field(..., ge=0.0)
    image_size: Optional[ImageSize] = None


class ModelsInfoResponse(BaseModel):
    active_model: str
    available_models: List[str]
    loaded: bool
    default_confidence: float
    error: Optional[str] = None


# ============== RAG RECIPE SUGGESTION SCHEMAS ==============


class IngredientItem(BaseModel):
    name: str = Field(..., description="Tên nguyên liệu")
    quantity: str = Field(default="", description="Số lượng")
    unit: str = Field(default="", description="Đơn vị")


class RecipeInput(BaseModel):
    id: str = Field(..., description="ID công thức từ Backend MySQL")
    name: str = Field(..., description="Tên món ăn")
    description: Optional[str] = None
    steps: Optional[str] = None
    ingredients: List[IngredientItem] = Field(default_factory=list)
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    difficulty: Optional[str] = None
    servings: Optional[int] = None
    cuisine_type: Optional[str] = None
    diet_tags: Optional[List[str]] = None


class RecipeSuggestRequest(BaseModel):
    user_ingredients: List[str] = Field(
        default_factory=list,
        description="Danh sách nguyên liệu người dùng có",
        json_schema_extra={"example": ["Trứng gà", "Cà chua", "Hành lá"]},
    )
    recipes: Optional[List[RecipeInput]] = Field(
        default=None,
        description="Danh sách công thức từ MySQL Backend (nếu bỏ trống sẽ dùng FoodDatabase 96 món).",
    )
    top_k: int = Field(default=5, ge=1, le=20)
    preferences: Optional[Dict[str, Any]] = None
    query: Optional[str] = None


class AlternativeRecipe(BaseModel):
    id: str
    name: str
    matched_count: int
    missing_count: int
    matched_ingredients: List[str] = Field(default_factory=list)
    missing_ingredients: List[str] = Field(default_factory=list)
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    difficulty: Optional[str] = None
    description: Optional[str] = None


class RecipeSuggestResponse(BaseModel):
    best_recipe: Optional[str] = None
    recipe_id: Optional[str] = None
    reason: Optional[str] = None
    image_url: Optional[str] = None
    cook_time_minutes: Optional[int] = None
    difficulty: Optional[str] = None
    servings: Optional[int] = None
    matched_ingredients: List[str] = Field(default_factory=list)
    missing_ingredients: List[str] = Field(default_factory=list)
    substitutions: List[str] = Field(default_factory=list)
    instructions: List[str] = Field(default_factory=list)
    alternative_recipes: List[AlternativeRecipe] = Field(default_factory=list)
    source: str = Field(default="ai_rag")


# ============== CHAT SCHEMAS ==============


class CreateChatSessionRequest(BaseModel):
    id: Optional[str] = Field(default=None, description="Tùy chọn ID phiên đồng bộ từ Backend")
    title: Optional[str] = None


class SendChatMessageRequest(BaseModel):
    message: str = Field(..., min_length=1)
    recipes: Optional[List[Dict[str, Any]]] = None
    user_pantry: Optional[List[str]] = None
    user_context: Optional[Dict[str, Any]] = None
