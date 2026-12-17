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
