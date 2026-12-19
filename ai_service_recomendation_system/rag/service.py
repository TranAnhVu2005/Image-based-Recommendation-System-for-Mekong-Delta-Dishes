"""
Dịch vụ gợi ý công thức nấu ăn dựa trên RAG (`RAGService`).
Phối hợp FoodDatabase, HybridRetriever, Prompt Builder và LLMClient:
- Ưu tiên dùng danh sách `recipes` động do Spring Boot Backend gửi sang khi có.
- Bám sát công thức truy xuất được để hạn chế bịa nguyên liệu/món ăn.
- Tự động trả kết quả xếp hạng nội bộ (deterministic) khi LLM tắt (`SUGGEST_USE_LLM=false`) hoặc gặp lỗi mạng.
"""

from __future__ import annotations

import logging
import os
from typing import Any, Dict, List, Optional

from .food_db import FoodDatabase, get_food_database
from .llm_client import LLMClient, get_llm_client
from .prompt_builder import SYSTEM_PROMPT, build_recipe_suggestion_prompt
from .retriever import HybridRetriever

logger = logging.getLogger(__name__)


def _build_alternative_payload(alt: Dict[str, Any]) -> Dict[str, Any]:
    rec = alt["recipe"]
    return {
        "id": rec["id"],
        "name": rec["name"],
        "matched_count": len(alt["matched_ingredients"]),
        "missing_count": len(alt["missing_ingredients"]),
        "matched_ingredients": list(alt["matched_ingredients"]),
        "missing_ingredients": list(alt["missing_ingredients"]),
        "image_url": rec.get("image_url") or None,
        "cook_time_minutes": rec.get("cook_time_minutes"),
        "difficulty": rec.get("difficulty"),
        "description": rec.get("description") or None,
    }


def _extract_instructions_list(recipe: Dict[str, Any]) -> List[str]:
    instructions: List[str] = []
    for step in recipe.get("instructions", []):
        if isinstance(step, dict):
            text = step.get("text")
            if text:
                instructions.append(str(text).strip())
            else:
                step_num = step.get("step_number", len(instructions) + 1)
                title = (step.get("title") or "").strip()
                desc = (step.get("description") or "").strip()
                prefix = f"Bước {step_num}: {title} - " if title else f"Bước {step_num}: "
                instructions.append(f"{prefix}{desc}".strip())
        elif isinstance(step, str) and step.strip():
            instructions.append(step.strip())
    return instructions


class RAGService:
    """End-to-End RAG Recipe Suggestion Service."""

    def __init__(
        self,
        food_db: Optional[FoodDatabase] = None,
        llm_client: Optional[LLMClient] = None,
    ):
        self.food_db = food_db or get_food_database()
        self.retriever = HybridRetriever(self.food_db)
        self._explicit_llm = llm_client is not None
        self.llm_client = llm_client or get_llm_client()

    def suggest_recipe(
        self,
        user_ingredients: List[str],
        preferences: Optional[Dict[str, Any]] = None,
        top_k: Optional[int] = None,
        query: Optional[str] = None,
        recipes: Optional[List[Dict[str, Any]]] = None,
        use_llm: Optional[bool] = None,
    ) -> Dict[str, Any]:
        """Run end-to-end grounded RAG suggestion with deterministic fallback."""
        retrieved = self.retriever.retrieve(
            user_ingredients=user_ingredients,
            query=query,
            preferences=preferences,
            top_k=top_k,
            recipes=recipes,
        )

        if not retrieved:
            return {
                "best_recipe": None,
                "recipe_id": None,
                "reason": "Bếp Quê hiện chưa có công thức phù hợp với nguyên liệu của bạn.",
                "image_url": None,
                "cook_time_minutes": None,
                "difficulty": None,
                "servings": None,
                "matched_ingredients": [],
                "missing_ingredients": [],
                "substitutions": [],
                "instructions": [],
                "alternative_recipes": [],
                "source": "ai_rag",
            }

        retrieved_by_id = {item["recipe"]["id"]: item for item in retrieved}
        retrieved_by_name = {item["recipe"]["name"].lower(): item for item in retrieved}

        # Tách riêng luồng gợi ý nhanh (Quét ảnh / Tủ bếp) khỏi LLM Modal để phản hồi < 5ms.
        # Bật lại LLM cho suggest_recipe bằng biến môi trường SUGGEST_USE_LLM=true nếu cần.
        allow_llm = (
            use_llm
            if use_llm is not None
            else (
                self._explicit_llm
                or os.getenv("SUGGEST_USE_LLM", "false").strip().lower()
                in ("1", "true", "yes")
            )
        )
        if allow_llm and self.llm_client.is_configured:
            prompt = build_recipe_suggestion_prompt(user_ingredients, retrieved, query=query)
            try:
                llm_response = self.llm_client.generate_json(
                    prompt=prompt,
                    system_prompt=SYSTEM_PROMPT,
                    temperature=0.2,
                )
                if llm_response and llm_response.get("best_recipe"):
                    # Ground strictly to retrieved records (zero-hallucination guard)
                    cand_id = str(llm_response.get("recipe_id") or "").strip()
                    cand_name = str(llm_response.get("best_recipe") or "").strip().lower()
                    matched_entry = (
                        retrieved_by_id.get(cand_id)
                        or retrieved_by_name.get(cand_name)
                        or retrieved[0]
                    )
                    rec = matched_entry["recipe"]
                    alts = [
                        _build_alternative_payload(alt)
                        for alt in retrieved
                        if alt["recipe"]["id"] != rec["id"]
                    ][:3]

                    instructions = llm_response.get("instructions")
                    if not isinstance(instructions, list) or not instructions:
                        instructions = _extract_instructions_list(rec)

                    return {
                        "best_recipe": rec["name"],
                        "recipe_id": rec["id"],
                        "reason": str(llm_response.get("reason") or "").strip()
                        or f"Khớp {len(matched_entry['matched_ingredients'])}/{len(rec.get('ingredients', []))} nguyên liệu.",
                        "image_url": rec.get("image_url") or None,
                        "cook_time_minutes": rec.get("cook_time_minutes"),
                        "difficulty": rec.get("difficulty"),
                        "servings": rec.get("servings"),
                        "matched_ingredients": matched_entry["matched_ingredients"],
                        "missing_ingredients": matched_entry["missing_ingredients"],
                        "substitutions": [
                            str(s).strip()
                            for s in (llm_response.get("substitutions") or [])
                            if str(s).strip()
                        ],
                        "instructions": [str(s).strip() for s in instructions if str(s).strip()],
                        "alternative_recipes": alts,
                        "source": "ai_rag",
                    }
            except Exception as exc:
                logger.warning("[RAGService] LLM generation unavailable (%s); using deterministic RAG.", exc)

        # Deterministic grounded RAG response directly from Top-K retrieved records
        top_match = retrieved[0]
        recipe = top_match["recipe"]
        alternatives = [_build_alternative_payload(alt) for alt in retrieved[1:4]]

        return {
            "best_recipe": recipe["name"],
            "recipe_id": recipe["id"],
            "reason": (
                f"Khớp {len(top_match['matched_ingredients'])}/{len(recipe.get('ingredients', []))} "
                f"nguyên liệu trong công thức."
            ),
            "image_url": recipe.get("image_url") or None,
            "cook_time_minutes": recipe.get("cook_time_minutes"),
            "difficulty": recipe.get("difficulty"),
            "servings": recipe.get("servings"),
            "matched_ingredients": top_match["matched_ingredients"],
            "missing_ingredients": top_match["missing_ingredients"],
            "substitutions": [],
            "instructions": _extract_instructions_list(recipe),
            "alternative_recipes": alternatives,
            "source": "ai_rag_deterministic",
        }


_rag_service: Optional[RAGService] = None


def get_rag_service() -> RAGService:
    global _rag_service
    if _rag_service is None:
        _rag_service = RAGService()
    return _rag_service


def reset_rag_service() -> None:
    global _rag_service
    _rag_service = None
