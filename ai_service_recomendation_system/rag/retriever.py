"""
Hybrid Recipe Retriever.
Combines exact & Vietnamese regional synonym ingredient overlap with text relevance.
Supports BOTH:
- Dynamic recipe candidates forwarded by Spring Boot Backend (MySQL source of truth)
- Curated local 96-recipe FoodDatabase (`rag/data_book.json`)
"""

from __future__ import annotations

import logging
import os
import re
from typing import Any, Dict, List, Optional, Tuple

from core.text_utils import remove_accents
from .food_db import (
    FoodDatabase,
    filter_recipe_list,
    get_food_database,
    normalize_external_recipes,
)

logger = logging.getLogger(__name__)

# Vietnamese culinary synonyms spanning Northern & Mekong Delta (ĐBSCL) dialects
SYNONYMS = [
    {"thịt lợn", "thịt heo", "nạc lợn", "nạc heo", "thịt ba chỉ", "ba chỉ", "sườn heo", "sườn non"},
    {"khổ qua", "mướp đắng"},
    {"dưa leo", "dưa chuột"},
    {"củ đậu", "củ sắn", "sắn nước"},
    {"bắp ngô", "bắp", "ngô"},
    {"bí đao", "bí xanh", "bầu"},
    {"thịt bò", "bò", "thịt bò nạc", "bắp bò"},
    {"thịt gà", "gà", "thịt ức gà", "ức gà", "đùi gà", "cánh gà", "gà ta"},
    {"đậu hũ", "đậu phụ", "tàu hũ"},
    {"súp lơ xanh", "bông cải xanh"},
    {"súp lơ", "súp lơ trắng", "bông cải trắng"},
    {"củ cải", "củ cải trắng"},
    {"mướp hương", "mướp"},
    {"trứng gà", "trứng vịt", "trứng"},
    {"cà chua", "cà chua bi"},
    {"hành lá", "hành hoa"},
    {"hành khô", "hành tím"},
    {"xì dầu", "nước tương"},
    {"mì chính", "bột ngọt"},
    {"nước hàng", "nước màu"},
    {"bí đỏ", "bí ngô"},
    {"ớt chuông", "ớt đà lạt", "ớt ngọt"},
]

_NORMALIZED_SYNONYMS = [{remove_accents(s) for s in syn_set} for syn_set in SYNONYMS]

_QUERY_STOP_WORDS = {
    "và", "có", "thể", "làm", "món", "gì", "nấu", "như", "nào", "cách",
    "cho", "tôi", "mình", "một", "những", "các", "ít", "nhiều", "trong",
    "truyền", "thống", "hương", "vị", "bữa", "cơm", "gia", "đình",
    "ngon", "quen", "thuộc", "phù", "hợp", "đơn", "giản", "đậm", "đà",
    "với", "từ", "của", "bạn", "hôm", "nay", "ăn", "tủ", "lạnh",
}


def are_synonyms(a: str, b: str) -> bool:
    """Check whether two Vietnamese ingredient labels refer to the same ingredient."""
    a_clean = a.lower().strip()
    b_clean = b.lower().strip()
    if not a_clean or not b_clean:
        return False
    if a_clean == b_clean:
        return True

    for syn_set in SYNONYMS:
        if a_clean in syn_set and b_clean in syn_set:
            return True

    words_a = a_clean.split()
    words_b = b_clean.split()
    if len(words_a) >= 2 and len(words_b) >= 2:
        set_a, set_b = set(words_a), set(words_b)
        if set_a == set_b or set_a.issubset(set_b) or set_b.issubset(set_a):
            return True

    norm_a = remove_accents(a_clean)
    norm_b = remove_accents(b_clean)
    if norm_a == norm_b:
        # Guard distinct short accented words: e.g. "bơ" vs "bò", "cá" vs "cà"
        if (a_clean != norm_a or b_clean != norm_b) and len(norm_a) <= 3 and a_clean != b_clean:
            return False
        return True

    for norm_set in _NORMALIZED_SYNONYMS:
        if norm_a in norm_set and norm_b in norm_set:
            return True

    return False


def _tokenize_query(text: str) -> set[str]:
    tokens = re.findall(r"[^\W\d_]+", text.lower(), flags=re.UNICODE)
    return {tok for tok in tokens if tok and tok not in _QUERY_STOP_WORDS}


class HybridRetriever:
    """Retriever combining exact/synonym ingredient coverage and text relevance."""

    def __init__(self, food_db: Optional[FoodDatabase] = None):
        self.food_db = food_db or get_food_database()
        self.default_top_k = int(os.getenv("RAG_TOP_K", "5"))

    def _match_ingredients(
        self,
        user_ingredients: List[str],
        recipe_ingredients: List[Dict[str, Any]],
    ) -> Tuple[List[str], List[str], float]:
        matched: List[str] = []
        missing: List[str] = []
        recipe_names = [ing["name"] for ing in recipe_ingredients if ing.get("name")]

        for r_name in recipe_names:
            if any(are_synonyms(u_name, r_name) for u_name in user_ingredients):
                matched.append(r_name)
            else:
                missing.append(r_name)

        total = len(recipe_names)
        overlap_ratio = len(matched) / total if total > 0 else 0.0
        return matched, missing, overlap_ratio

    def _calculate_text_relevance(self, query: str, recipe: Dict[str, Any]) -> Tuple[float, int]:
        if not query:
            return 0.0, 0

        filtered_terms = _tokenize_query(query)
        if not filtered_terms:
            return 0.0, 0

        title_terms = _tokenize_query(recipe.get("name", ""))
        target_text = f"{recipe.get('description', '')} {' '.join(recipe.get('diet_tags', []))}"
        desc_terms = _tokenize_query(target_text)

        title_matches = filtered_terms.intersection(title_terms)
        desc_matches = filtered_terms.intersection(desc_terms) - title_matches

        score = (len(title_matches) * 2.5 + len(desc_matches) * 0.5) / (len(filtered_terms) * 1.5)
        return min(round(score, 4), 1.0), len(title_matches)

    def retrieve(
        self,
        user_ingredients: Optional[List[str]] = None,
        query: Optional[str] = None,
        preferences: Optional[Dict[str, Any]] = None,
        top_k: Optional[int] = None,
        recipes: Optional[List[Dict[str, Any]]] = None,
    ) -> List[Dict[str, Any]]:
        """
        Retrieve Top-K relevant recipes.
        When `recipes` is provided by Backend, operates strictly on those live DB records;
        otherwise searches the curated local FoodDatabase.
        """
        k = max(1, top_k or self.default_top_k)
        user_ings = [i.strip() for i in (user_ingredients or []) if i and i.strip()]
        prefs = preferences or {}

        source_recipes = (
            normalize_external_recipes(recipes)
            if recipes
            else self.food_db.get_all_recipes()
        )
        candidate_recipes = filter_recipe_list(
            source_recipes,
            difficulty=prefs.get("difficulty"),
            max_cook_time=prefs.get("cook_time_max"),
            cuisine_type=prefs.get("cuisine_type"),
            diet_tags=prefs.get("diet_tags") if isinstance(prefs.get("diet_tags"), list) else None,
        )

        # If metadata filters emptied all candidates, gracefully relax to unfiltered pool
        if not candidate_recipes and source_recipes and prefs:
            candidate_recipes = source_recipes

        scored_candidates: List[Dict[str, Any]] = []
        for recipe in candidate_recipes:
            matched, missing, overlap_ratio = self._match_ingredients(
                user_ings, recipe.get("ingredients", [])
            )
            text_score, title_matches = (
                self._calculate_text_relevance(query, recipe) if query else (0.0, 0)
            )

            if user_ings:
                if len(matched) == 0:
                    continue
                availability = len(matched) / max(1, len(user_ings))
                combined_score = (overlap_ratio * 0.65) + (availability * 0.15) + (text_score * 0.20)
            else:
                if title_matches == 0 or text_score < 0.25:
                    continue
                combined_score = text_score

            scored_candidates.append(
                {
                    "recipe": recipe,
                    "matched_ingredients": matched,
                    "missing_ingredients": missing,
                    "overlap_score": round(overlap_ratio, 4),
                    "text_score": round(text_score, 4),
                    "combined_score": round(combined_score, 4),
                }
            )

        scored_candidates.sort(
            key=lambda x: (
                x["combined_score"],
                len(x["matched_ingredients"]),
                -len(x["missing_ingredients"]),
            ),
            reverse=True,
        )
        return scored_candidates[:k]
