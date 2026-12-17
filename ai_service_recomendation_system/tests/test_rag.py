"""
Unit & Integration Tests for Grounded RAG Recipe Suggestion.
Covers:
- Curated 96-recipe FoodDatabase integrity
- Vietnamese regional synonym matching (ĐBSCL & Northern variants)
- Dynamic Backend MySQL `recipes` payload support
- Zero-hallucination no-result handling
- Grounding guard against LLM hallucinated recipe IDs
- Deterministic fallback when LLM is unconfigured/offline
"""

from __future__ import annotations

from core.config import LLMSettings
from rag import (
    FoodDatabase,
    HybridRetriever,
    LLMClient,
    RAGService,
    are_synonyms,
    build_recipe_suggestion_prompt,
    get_food_database,
)


class TestFoodDatabaseAndSynonyms:
    def test_database_has_96_recipes(self):
        db = get_food_database()
        recipes = db.get_all_recipes()
        assert len(recipes) == 96
        assert db.data_source == "json"

    def test_recipe_schema_integrity(self):
        db = get_food_database()
        for rec in db.get_all_recipes():
            assert rec["id"]
            assert rec["name"]
            assert len(rec["ingredients"]) > 0
            assert len(rec["instructions"]) > 0

    def test_vietnamese_regional_synonyms(self):
        assert are_synonyms("Thịt heo", "Thịt lợn")
        assert are_synonyms("Khổ qua", "Mướp đắng")
        assert are_synonyms("Đậu hũ", "Đậu phụ")
        assert are_synonyms("Dưa leo", "Dưa chuột")
        assert are_synonyms("Bắp", "Ngô")
        assert not are_synonyms("cá", "cà")
        assert not are_synonyms("bò", "bơ")


class TestHybridRetrieverAndDynamicBackendRecipes:
    def test_retrieve_egg_and_tomato(self):
        retriever = HybridRetriever(get_food_database())
        results = retriever.retrieve(user_ingredients=["Trứng gà", "Cà chua"], top_k=5)
        assert 1 <= len(results) <= 5
        assert len(results[0]["matched_ingredients"]) >= 1

    def test_dynamic_backend_recipes_are_honored(self):
        backend_recipes = [
            {
                "id": "mysql-custom-001",
                "name": "Canh chua cá lóc miền Tây",
                "description": "Đặc sản ĐBSCL thanh mát",
                "image_url": "http://127.0.0.1:5000/static/images/canh_chua.jpg",
                "cook_time_minutes": 25,
                "difficulty": "easy",
                "servings": 4,
                "ingredients": [
                    {"name": "Cà chua", "quantity": "2", "unit": "quả"},
                    {"name": "Đậu bắp", "quantity": "100", "unit": "g"},
                ],
                "steps": "Bước 1: Đun nước sôi.\nBước 2: Cho cà chua và đậu bắp vào.",
            }
        ]
        rag = RAGService(llm_client=LLMClient(LLMSettings(provider="none", model="deterministic")))
        result = rag.suggest_recipe(
            user_ingredients=["Cà chua", "Đậu bắp"],
            recipes=backend_recipes,
            top_k=3,
        )
        assert result["recipe_id"] == "mysql-custom-001"
        assert result["best_recipe"] == "Canh chua cá lóc miền Tây"
        assert result["image_url"] == "http://127.0.0.1:5000/static/images/canh_chua.jpg"
        assert set(result["matched_ingredients"]) == {"Cà chua", "Đậu bắp"}
        assert result["missing_ingredients"] == []
        assert len(result["instructions"]) == 2


class TestZeroHallucinationAndGrounding:
    def test_foreign_ingredients_return_no_result(self):
        rag = RAGService(llm_client=LLMClient(LLMSettings(provider="none", model="deterministic")))
        result = rag.suggest_recipe(
            user_ingredients=["socola đen nguyên chất", "phô mai parmesan", "whipping cream"]
        )
        assert result["best_recipe"] is None
        assert result["recipe_id"] is None
        assert "chưa có công thức phù hợp" in result["reason"]

    def test_nonexistent_dish_query_returns_no_result(self):
        rag = RAGService(llm_client=LLMClient(LLMSettings(provider="none", model="deterministic")))
        result = rag.suggest_recipe(
            user_ingredients=[],
            query="Cách làm sushi cá hồi Nhật Bản truyền thống?",
        )
        assert result["best_recipe"] is None
        assert result["recipe_id"] is None

    def test_llm_hallucinated_dish_is_grounded_to_retrieved_db_record(self):
        class HallucinatingLLM(LLMClient):
            def __init__(self):
                super().__init__(LLMSettings(provider="gemini", model="mock", api_key="valid-test-key"))

            def generate_json(self, prompt, system_prompt=None, temperature=0.2):
                return {
                    "best_recipe": "Pizza Hải Sản Ý",
                    "recipe_id": "fake-999",
                    "reason": "Món ngon",
                    "instructions": ["Bước 1: Nướng bánh"],
                }

        rag = RAGService(llm_client=HallucinatingLLM())
        result = rag.suggest_recipe(user_ingredients=["Trứng gà", "Cà chua"], top_k=3)
        # Must ground to an actual recipe from the 96-recipe DB, NOT "Pizza Hải Sản Ý"
        assert result["recipe_id"] != "fake-999"
        assert result["best_recipe"] != "Pizza Hải Sản Ý"
        assert result["source"] == "ai_rag"
        assert len(result["alternative_recipes"]) >= 1

    def test_prompt_builder_stays_bounded(self):
        retriever = HybridRetriever(get_food_database())
        retrieved = retriever.retrieve(user_ingredients=["Trứng gà", "Cà chua"], top_k=3)
        prompt = build_recipe_suggestion_prompt(["Trứng gà", "Cà chua"], retrieved)
        assert "CÔNG THỨC TRÍCH XUẤT TỪ DATABASE:" in prompt
        assert len(prompt) < 15000
