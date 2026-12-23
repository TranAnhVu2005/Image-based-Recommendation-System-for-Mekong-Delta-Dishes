"""
Trình nạp và quản lý cơ sở tri thức 96 công thức nấu ăn ĐBSCL cục bộ (`rag/data_book.json`) dùng cho RAG và kiểm thử độc lập.

Food Database Access Layer.
Manages the 96 traditional Vietnamese recipes from the NCKH research dataset (TSV2026-122).
Supports:
1. Dynamic recipe lists forwarded per-request by Spring Boot Backend (highest priority).
2. Local curated `rag/data_book.json` (self-contained, ideal for local dev & Modal serverless).
3. Optional MySQL loading ONLY when `DATABASE_URL` is explicitly configured.
"""

from __future__ import annotations

import json
import logging
import os
import re
from typing import Any, Dict, List, Optional

from core.text_utils import remove_accents

logger = logging.getLogger(__name__)


def _parse_steps_text_to_list(steps_text: str) -> List[Dict[str, Any]]:
    """Convert flat multiline steps text (e.g. from Spring Boot payload) to structured steps."""
    if not steps_text or not steps_text.strip():
        return []
    lines = [line.strip() for line in steps_text.strip().splitlines() if line.strip()]
    parsed: List[Dict[str, Any]] = []
    for idx, line in enumerate(lines, 1):
        clean = re.sub(r"^(?:Bước|Buoc)\s*\d+\s*[:.\-]?\s*", "", line, flags=re.IGNORECASE)
        clean = re.sub(r"^\d+[\.\)]\s*", "", clean)
        parsed.append(
            {
                "step_number": idx,
                "title": "",
                "description": clean.strip(),
                "tip": None,
                "text": line,
            }
        )
    return parsed


def normalize_recipe_record(item: Dict[str, Any], fallback_idx: int = 1) -> Dict[str, Any]:
    """Normalize either a local data_book.json item or a Spring Boot RecipeInput payload."""
    recipe_id = str(item.get("id") or f"recipe-book-{fallback_idx:04d}")
    name = str(item.get("name") or "").strip()

    raw_instructions = item.get("instructions")
    steps_list: List[Dict[str, Any]] = []
    steps_lines: List[str] = []

    if isinstance(raw_instructions, list) and raw_instructions:
        for step in raw_instructions:
            if isinstance(step, dict):
                step_num = step.get("step_number", len(steps_list) + 1)
                title = step.get("title") or ""
                desc = step.get("description") or ""
                tip = step.get("tip")
                step_str = f"Bước {step_num}: "
                if title:
                    step_str += f"**{title}** - "
                step_str += desc
                if tip:
                    step_str += f" (Mẹo: {tip})"
                steps_list.append(
                    {
                        "step_number": step_num,
                        "title": title,
                        "description": desc,
                        "tip": tip,
                        "text": step_str,
                    }
                )
                steps_lines.append(step_str)
            elif isinstance(step, str) and step.strip():
                step_num = len(steps_list) + 1
                steps_list.append(
                    {
                        "step_number": step_num,
                        "title": "",
                        "description": step.strip(),
                        "tip": None,
                        "text": step.strip(),
                    }
                )
                steps_lines.append(step.strip())
    elif item.get("steps"):
        raw_steps = str(item["steps"])
        steps_list = _parse_steps_text_to_list(raw_steps)
        steps_lines = [s["text"] for s in steps_list]

    raw_ingredients = item.get("ingredients") or []
    normalized_ingredients: List[Dict[str, Any]] = []
    for ing in raw_ingredients:
        if isinstance(ing, dict):
            ing_name = str(ing.get("name") or "").strip()
            if not ing_name:
                continue
            normalized_ingredients.append(
                {
                    "name": ing_name,
                    "normalized_name": remove_accents(ing_name),
                    "quantity": str(ing.get("quantity") or "").strip(),
                    "unit": str(ing.get("unit") or "").strip(),
                    "is_optional": bool(ing.get("is_optional", False)),
                    "category_id": str(ing.get("category_id") or ""),
                }
            )
        elif isinstance(ing, str) and ing.strip():
            normalized_ingredients.append(
                {
                    "name": ing.strip(),
                    "normalized_name": remove_accents(ing.strip()),
                    "quantity": "",
                    "unit": "",
                    "is_optional": False,
                    "category_id": "",
                }
            )

    raw_tags = item.get("diet_tags") or []
    if isinstance(raw_tags, str):
        try:
            raw_tags = json.loads(raw_tags)
        except Exception:
            raw_tags = [t.strip() for t in raw_tags.split(",") if t.strip()]

    return {
        "id": recipe_id,
        "name": name,
        "normalized_name": remove_accents(name),
        "description": str(item.get("description") or "").strip(),
        "image_url": str(item.get("image_url") or "").strip(),
        "cook_time_minutes": int(item.get("cook_time_minutes") or 30),
        "difficulty": str(item.get("difficulty") or "easy").strip().lower(),
        "servings": int(item.get("servings") or 2),
        "cuisine_type": str(item.get("cuisine_type") or "Vietnamese").strip(),
        "diet_tags": list(raw_tags) if isinstance(raw_tags, list) else [],
        "ingredients": normalized_ingredients,
        "instructions": steps_list,
        "steps": "\n".join(steps_lines),
        "steps_text": "\n".join(steps_lines),
        "source": str(item.get("source") or ""),
    }


def normalize_external_recipes(raw_recipes: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    """Normalize a dynamic list of recipes provided by Spring Boot Backend."""
    return [
        normalize_recipe_record(item, idx)
        for idx, item in enumerate(raw_recipes, 1)
        if isinstance(item, dict) and item.get("name")
    ]


def filter_recipe_list(
    recipes: List[Dict[str, Any]],
    difficulty: Optional[str] = None,
    max_cook_time: Optional[int] = None,
    cuisine_type: Optional[str] = None,
    diet_tags: Optional[List[str]] = None,
) -> List[Dict[str, Any]]:
    """Filter a list of normalized recipes by difficulty, cook time, cuisine, and diet tags."""
    results = list(recipes)

    if difficulty:
        diff_clean = remove_accents(str(difficulty))
        diff_map = {
            "de": "easy",
            "easy": "easy",
            "trung binh": "medium",
            "medium": "medium",
            "kho": "hard",
            "hard": "hard",
        }
        mapped = diff_map.get(diff_clean, diff_clean)
        results = [r for r in results if str(r.get("difficulty", "")).lower() == mapped]

    if max_cook_time is not None:
        try:
            limit = int(max_cook_time)
            results = [r for r in results if int(r.get("cook_time_minutes") or 0) <= limit]
        except (TypeError, ValueError):
            pass

    if cuisine_type:
        c_clean = remove_accents(str(cuisine_type))
        results = [r for r in results if c_clean in remove_accents(str(r.get("cuisine_type", "")))]

    if diet_tags:
        required = {remove_accents(str(tag)) for tag in diet_tags if str(tag).strip()}
        if required:
            results = [
                r
                for r in results
                if required.issubset({remove_accents(str(t)) for t in r.get("diet_tags", [])})
            ]

    return results


class FoodDatabase:
    """Central repository for the curated 96 traditional Vietnamese recipes."""

    def __init__(self, json_path: Optional[str] = None, database_url: Optional[str] = None):
        base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        candidates = [
            json_path,
            os.getenv("FOOD_DB_PATH"),
            os.path.join(os.path.dirname(os.path.abspath(__file__)), "data_book.json"),
            os.path.join(base_dir, "rag", "data_book.json"),
        ]
        self.json_path = next((p for p in candidates if p and os.path.exists(p)), None)
        self.database_url = (database_url if database_url is not None else os.getenv("DATABASE_URL", "")).strip()
        self._recipes: List[Dict[str, Any]] = []
        self._recipes_by_id: Dict[str, Dict[str, Any]] = {}
        self.data_source: str = "unloaded"
        self.load_data()

    def load_from_mysql(self) -> bool:
        """Load recipes from MySQL ONLY when DATABASE_URL is explicitly configured."""
        if not self.database_url:
            return False

        try:
            from sqlalchemy import create_engine, text

            engine = create_engine(
                self.database_url,
                pool_pre_ping=True,
                connect_args={"connect_timeout": 2},
            )
            with engine.connect() as conn:
                recipes_res = conn.execute(
                    text(
                        """
                        SELECT id, name, description, image_url, cook_time_minutes, difficulty, servings,
                               cuisine_type, diet_tags, source
                        FROM recipes
                        """
                    )
                ).mappings().all()

                if not recipes_res:
                    return False

                ri_res = conn.execute(
                    text(
                        """
                        SELECT ri.recipe_id, COALESCE(i.name, ri.ingredient_id) AS name,
                               ri.quantity, ri.unit, ri.is_optional, i.category_id
                        FROM recipe_ingredients ri
                        LEFT JOIN ingredients i ON ri.ingredient_id = i.id
                        ORDER BY ri.recipe_id, ri.sort_order
                        """
                    )
                ).mappings().all()

                steps_res = conn.execute(
                    text(
                        """
                        SELECT recipe_id, step_number, title, description, tip
                        FROM recipe_steps
                        ORDER BY recipe_id, step_number
                        """
                    )
                ).mappings().all()

                ingredients_by_recipe: Dict[str, List[Dict[str, Any]]] = {}
                for row in ri_res:
                    rid = str(row["recipe_id"])
                    ingredients_by_recipe.setdefault(rid, []).append(
                        {
                            "name": row["name"] or "",
                            "quantity": row["quantity"] or "",
                            "unit": row["unit"] or "",
                            "is_optional": bool(row["is_optional"]),
                            "category_id": row["category_id"] or "",
                        }
                    )

                steps_by_recipe: Dict[str, List[Dict[str, Any]]] = {}
                for row in steps_res:
                    rid = str(row["recipe_id"])
                    steps_by_recipe.setdefault(rid, []).append(
                        {
                            "step_number": row["step_number"],
                            "title": row["title"],
                            "description": row["description"] or "",
                            "tip": row["tip"],
                        }
                    )

                normalized: List[Dict[str, Any]] = []
                for idx, row in enumerate(recipes_res, 1):
                    rid = str(row["id"])
                    record = dict(row)
                    record["ingredients"] = ingredients_by_recipe.get(rid, [])
                    record["instructions"] = steps_by_recipe.get(rid, [])
                    normalized.append(normalize_recipe_record(record, idx))

                self._recipes = normalized
                self._recipes_by_id = {r["id"]: r for r in self._recipes}
                self.data_source = "mysql"
                logger.info("Loaded %d recipes from MySQL.", len(self._recipes))
                return True
        except Exception as exc:
            logger.info("MySQL unavailable (%s), falling back to local JSON dataset.", exc)
            return False

    def load_data(self) -> None:
        """Load curated recipe dataset (optional MySQL -> local data_book.json)."""
        if self.load_from_mysql():
            return

        if self.json_path and os.path.exists(self.json_path):
            try:
                with open(self.json_path, "r", encoding="utf-8") as fh:
                    raw_data = json.load(fh)
                self._recipes = [
                    normalize_recipe_record(item, idx)
                    for idx, item in enumerate(raw_data, 1)
                ]
                self._recipes_by_id = {r["id"]: r for r in self._recipes}
                self.data_source = "json"
                logger.info("Loaded %d recipes from %s", len(self._recipes), self.json_path)
                return
            except Exception as exc:
                logger.error("Failed to load recipes from JSON %s: %s", self.json_path, exc)

        logger.warning("No recipes loaded into FoodDatabase!")

    def get_all_recipes(self) -> List[Dict[str, Any]]:
        return list(self._recipes)

    def get_recipe_by_id(self, recipe_id: str) -> Optional[Dict[str, Any]]:
        return self._recipes_by_id.get(str(recipe_id))

    def search_by_name(self, query: str) -> List[Dict[str, Any]]:
        if not query:
            return []
        norm_q = remove_accents(query)
        return [r for r in self._recipes if norm_q in r["normalized_name"]]

    def filter_recipes(
        self,
        difficulty: Optional[str] = None,
        max_cook_time: Optional[int] = None,
        cuisine_type: Optional[str] = None,
        diet_tags: Optional[List[str]] = None,
    ) -> List[Dict[str, Any]]:
        return filter_recipe_list(
            self._recipes,
            difficulty=difficulty,
            max_cook_time=max_cook_time,
            cuisine_type=cuisine_type,
            diet_tags=diet_tags,
        )


_db_instance: Optional[FoodDatabase] = None


def get_food_database() -> FoodDatabase:
    """Singleton getter for FoodDatabase."""
    global _db_instance
    if _db_instance is None:
        _db_instance = FoodDatabase()
    return _db_instance
