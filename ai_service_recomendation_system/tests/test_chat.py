"""
Unit Tests for Refactored RAG Culinary ChatService.
Covers:
- <1ms rule-based Vietnamese ingredient extraction with anti-ambiguity guards
- Pantry-aware retrieval & dynamic Backend recipe cards
- Offline deterministic Markdown recipe fallback
- SSE streaming generator & session CRUD lifecycle
"""

from __future__ import annotations

import time

from core.config import LLMSettings
from rag import ChatService, LLMClient, extract_ingredients_rule


class TestRuleBasedIngredientExtraction:
    def test_anti_ambiguity_and_speed(self):
        t0 = time.perf_counter()
        res_toi = extract_ingredients_rule("Tôi có thịt lợn và khổ qua thì làm món gì?")
        elapsed_ms = (time.perf_counter() - t0) * 1000

        assert elapsed_ms < 50
        assert "tỏi" not in res_toi, "'Tôi' must never match 'tỏi'"
        assert "thịt lợn" in res_toi
        assert "khổ qua" in res_toi

    def test_real_garlic_and_seafood_detection(self):
        res_garlic = extract_ingredients_rule("Tôi có tỏi, ớt và sườn non")
        assert "tỏi" in res_garlic
        assert "ớt" in res_garlic
        assert "sườn non" in res_garlic

        res_fish = extract_ingredients_rule("Canh chua cá lóc miền Tây")
        assert "cá lóc" in res_fish
        assert "cà" not in res_fish

    def test_unaccented_sentence_and_greeting(self):
        res_unaccented = extract_ingredients_rule("toi co thit bo va ca chua")
        assert "tỏi" not in res_unaccented
        assert any("bò" in x for x in res_unaccented)
        assert any("cà chua" in x for x in res_unaccented)

        assert extract_ingredients_rule("Hôm nay trời đẹp quá, xin chào!") == []


class TestChatServiceFlows:
    def _make_offline_chat(self) -> ChatService:
        return ChatService(llm_client=LLMClient(LLMSettings(provider="none", model="deterministic")))

    def test_pantry_aware_chat_returns_structured_markdown_and_recipe_cards(self):
        chat = self._make_offline_chat()
        session = chat.create_session(title="Bữa tối")
        reply = chat.chat(
            session_id=session["id"],
            message="Gợi ý món ngon từ tủ lạnh của tôi",
            user_pantry=["Trứng gà", "Cà chua"],
        )
        assert reply["assistant_message"]["content"]
        assert "## 🍳" in reply["assistant_message"]["content"]
        assert len(reply["suggested_recipes"]) >= 1
        assert reply["suggested_recipes"][0]["id"]
        assert reply["metadata"]["recipes_found"] >= 1

    def test_streaming_chat_yields_chunks_and_persists_history(self):
        chat = self._make_offline_chat()
        session = chat.create_session(title="Stream Test")
        chunks = list(
            chat.stream_chat(
                session_id=session["id"],
                message="Tôi có thịt bò và hành tây, nấu gì?",
            )
        )
        assert len(chunks) >= 1
        full_text = "".join(chunks)
        assert "Nguyên liệu" in full_text
        history = chat.get_messages(session["id"])
        assert history is not None
        assert len(history) == 2
        assert history[1]["role"] == "assistant"

    def test_session_crud(self):
        chat = self._make_offline_chat()
        s = chat.create_session(title="Phiên 1", session_id="custom-sid-1")
        assert s["id"] == "custom-sid-1"
        assert any(item["id"] == "custom-sid-1" for item in chat.list_sessions())
        assert chat.delete_session("custom-sid-1") is True
        assert chat.get_messages("custom-sid-1") is None


class TestContextAwareIntentRouter:
    def _make_offline_chat(self) -> ChatService:
        return ChatService(llm_client=LLMClient(LLMSettings(provider="none", model="deterministic")))

    def test_empty_pantry_intent_returns_helpful_prompt_without_random_recipes(self):
        chat = self._make_offline_chat()
        s = chat.create_session(title="Empty Pantry")
        reply = chat.chat(
            session_id=s["id"],
            message="Trong tủ bếp nhà mình nấu được món gì ngon?",
            user_pantry=[],
            user_context={"user_name": "Vũ", "pantry_items": []},
        )
        assert reply["metadata"]["intent"] == "pantry_empty"
        assert "đang trống" in reply["assistant_message"]["content"]
        assert "Vũ" in reply["assistant_message"]["content"]
        assert reply["suggested_recipes"] == []

    def test_pantry_list_intent_shows_quantities(self):
        chat = self._make_offline_chat()
        s = chat.create_session(title="Pantry List")
        reply = chat.chat(
            session_id=s["id"],
            message="Tủ bếp mình đang có gì?",
            user_context={
                "pantry_items": [
                    {"name": "Thịt bò", "quantity": "500g"},
                    {"name": "Cà rốt", "quantity": "2 củ"},
                ]
            },
        )
        assert reply["metadata"]["intent"] == "pantry_list"
        assert "Thịt bò" in reply["assistant_message"]["content"]
        assert "500g" in reply["assistant_message"]["content"]

    def test_favorites_query_returns_saved_recipe_cards(self):
        chat = self._make_offline_chat()
        s = chat.create_session(title="Favorites")
        reply = chat.chat(
            session_id=s["id"],
            message="Mình đã lưu những món yêu thích nào?",
            user_context={
                "favorite_recipes": [
                    {
                        "id": "recipe-book-0001",
                        "name": "Cá lóc kho tộ",
                        "cook_time_minutes": 30,
                        "difficulty": "easy",
                    }
                ]
            },
        )
        assert reply["metadata"]["intent"] == "favorites_query"
        assert "Cá lóc kho tộ" in reply["assistant_message"]["content"]
        assert len(reply["suggested_recipes"]) == 1

    def test_recent_scan_shopping_and_app_help_intents(self):
        chat = self._make_offline_chat()
        s = chat.create_session(title="Multi Intent")

        r_scan = chat.chat(
            session_id=s["id"],
            message="Lúc nãy mình vừa quét ra gì?",
            user_context={"recent_scan": {"ingredients": ["Trứng vịt", "Mướp đắng"]}},
        )
        assert r_scan["metadata"]["intent"] == "recent_scan_query"
        assert "Trứng vịt" in r_scan["assistant_message"]["content"]

        r_shop = chat.chat(
            session_id=s["id"],
            message="Danh sách đi chợ cần mua gì?",
            user_context={"shopping_list": [{"name": "Nước mắm", "quantity": "1 chai"}]},
        )
        assert r_shop["metadata"]["intent"] == "shopping_query"
        assert "Nước mắm" in r_shop["assistant_message"]["content"]

        r_help = chat.chat(
            session_id=s["id"],
            message="Hẹn giờ nấu ăn và đọc to ở đâu?",
        )
        assert r_help["metadata"]["intent"] == "app_help"
        assert "Hẹn giờ" in r_help["assistant_message"]["content"]
