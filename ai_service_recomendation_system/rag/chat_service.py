"""
Dịch vụ Trợ lý nấu ăn RAG (Opop) cho đề tài TSV2026-122.
Các chức năng chính:
- Trích xuất nhanh nguyên liệu tiếng Việt (<1ms) bằng bộ regex biên dịch sẵn, có bộ lọc tránh nhầm từ không dấu (vd: "tôi" != "tỏi").
- Truy xuất bám sát dữ liệu thật từ danh sách món MySQL Backend gửi lên hoặc 96 công thức cục bộ trong `data_book.json`.
- Nhận ngữ cảnh Tủ bếp (`user_pantry`) để gợi ý sát với nguyên liệu người dùng đang có.
- Sinh câu trả lời qua LLM (Qwen2.5-7B-Instruct QLoRA trên Modal / OpenAI-compatible) và tự động dự phòng sang RAG nội bộ khi offline.
- Hỗ trợ streaming từng đoạn văn bản qua SSE (`stream_chat`).
"""

from __future__ import annotations

import logging
import os
import re
import uuid
from datetime import datetime, timezone
from typing import Any, Dict, Iterator, List, Optional, Tuple

from core.config import get_settings
from core.text_utils import format_ingredient_amount, remove_accents
from .food_db import FoodDatabase, get_food_database
from .llm_client import LLMClient, get_llm_client
from .prompt_builder import (
    CHAT_RECIPE_FORMAT_PROMPT,
    CHAT_SYSTEM_PROMPT,
    format_recipes_for_chat_context,
)
from .retriever import SYNONYMS, HybridRetriever

logger = logging.getLogger(__name__)

_BASE_INGREDIENTS: List[str] = [
    # Thịt & Gia cầm
    "thịt ba chỉ", "thịt lợn", "thịt heo", "nạc lợn", "nạc heo", "sườn non", "sườn heo", "sườn",
    "thịt bò nạc", "thịt bò", "bắp bò", "bò", "thịt gà", "ức gà", "đùi gà", "cánh gà", "gà ta", "gà",
    "thịt vịt", "vịt",
    # Hải sản
    "tôm sú", "tôm thẻ", "tôm khô", "tôm", "mực ống", "mực trứng", "mực",
    "cá lóc", "cá quả", "cá chép", "cá diêu hồng", "cá hồi", "cá basa", "cá thu", "cá trắm", "cá",
    "cua đồng", "cua biển", "cua", "nghêu", "sò", "ốc", "hến",
    # Trứng & Đậu
    "trứng gà", "trứng vịt", "trứng cút", "trứng",
    "đậu hũ", "đậu phụ", "tàu hũ", "đậu bắp", "đậu que", "đậu xanh", "đậu phộng",
    # Rau củ
    "cà chua bi", "cà chua", "dưa leo", "dưa chuột", "cà rốt", "khoai tây", "khoai lang", "khoai môn",
    "củ cải trắng", "củ cải", "bắp cải", "cải thảo", "cải ngọt", "cải thìa", "rau muống", "rau mồng tơi",
    "khổ qua", "mướp đắng", "mướp hương", "mướp", "bầu", "bí xanh", "bí đao", "bí đỏ", "bí ngô",
    "su su", "su hào", "cà tím", "bông cải xanh", "súp lơ xanh", "bông cải trắng", "súp lơ trắng", "súp lơ",
    "bắp ngô", "bắp", "ngô", "củ đậu", "củ sắn",
    # Nấm & Gia vị
    "nấm hương", "nấm rơm", "nấm kim châm", "nấm đùi gà", "mộc nhĩ", "nấm",
    "hành lá", "hành hoa", "hành tây", "hành tím", "hành khô", "tỏi", "sả", "gừng", "ớt chuông", "ớt", "chanh",
    # Tinh bột
    "bún tươi", "bún", "bánh phở", "phở", "miến", "mì", "cơm", "gạo", "bột mì",
]

# Các từ đơn âm tiết dễ bị hiểu nhầm khi bỏ dấu tiếng Việt (ví dụ: "Tôi" -> "toi" khác "tỏi").
_AMBIGUOUS_UNACCENTED = {
    "toi", "co", "va", "thi", "lam", "mon", "gi", "an", "o",
    "dau", "nao", "la", "cho", "minh", "nha", "con", "duoc", "khong", "bo", "ca", "ga",
}

_RECIPE_INTENT_KEYWORDS = (
    "cong thuc", "cach nau", "cach lam", "nau gi", "an gi", "recipe", "cook",
    "mon", "che bien", "lam sao", "huong dan", "goi y", "suggest", "nguyen lieu",
    "nau mon", "lam mon", "nau an", "chi tiet", "tu lanh", "thuc don", "canh", "kho", "xao",
)


def _build_vocab() -> List[Tuple[str, re.Pattern[str], re.Pattern[str], str]]:
    vocab = set(_BASE_INGREDIENTS)
    for syn_set in SYNONYMS:
        vocab.update(syn_set)
    compiled: List[Tuple[str, re.Pattern[str], re.Pattern[str], str]] = []
    for term in sorted(vocab, key=len, reverse=True):
        norm = remove_accents(term)
        pat_raw = re.compile(rf"(?<!\w){re.escape(term)}(?!\w)", re.IGNORECASE)
        pat_norm = re.compile(rf"(?<!\w){re.escape(norm)}(?!\w)", re.IGNORECASE)
        compiled.append((term, pat_raw, pat_norm, norm))
    return compiled


_PRECOMPUTED_VOCAB = _build_vocab()


def extract_ingredients_rule(message: str) -> List[str]:
    """Extract Vietnamese food ingredients from free-form text in <1ms without LLM calls."""
    if not message or not message.strip():
        return []

    msg_lower = f" {message.lower()} "
    msg_norm = f" {remove_accents(message)} "
    has_accents = msg_lower != msg_norm

    matched: List[str] = []
    matched_spans: List[Tuple[int, int]] = []

    for term, pat_raw, pat_norm, term_norm in _PRECOMPUTED_VOCAB:
        found = pat_raw.search(msg_lower)
        if not found:
            is_safe = (" " in term) or (term_norm not in _AMBIGUOUS_UNACCENTED and not has_accents)
            if is_safe:
                found = pat_norm.search(msg_norm)

        if found:
            span = found.span()
            overlaps = any(span[0] < ex[1] and span[1] > ex[0] for ex in matched_spans)
            if not overlaps:
                matched.append(term)
                matched_spans.append(span)

    return matched


def _should_search_recipes(message: str) -> bool:
    norm = remove_accents(message)
    return any(kw in norm for kw in _RECIPE_INTENT_KEYWORDS)


def _format_steps_markdown(recipe: Dict[str, Any]) -> str:
    instructions = recipe.get("instructions") or []
    if instructions:
        lines: List[str] = []
        for idx, step in enumerate(instructions, 1):
            if isinstance(step, dict):
                title = (step.get("title") or "").strip()
                desc = (step.get("description") or "").strip()
                tip = (step.get("tip") or "").strip()
                body = f"**{title}:** {desc}" if title else desc
                if tip:
                    body += f" *(Mẹo: {tip})*"
                lines.append(f"{idx}. {body}")
            elif isinstance(step, str) and step.strip():
                lines.append(f"{idx}. {step.strip()}")
        if lines:
            return "\n".join(lines)
    steps_raw = str(recipe.get("steps_text") or recipe.get("steps") or "").strip()
    return steps_raw or "1. Chuẩn bị nguyên liệu và chế biến theo khẩu vị gia đình."


def _build_structured_recipe_markdown(
    retrieved: List[Dict[str, Any]],
    user_pantry: Optional[List[str]] = None,
) -> str:
    if not retrieved:
        return ""

    best = retrieved[0]
    recipe = best["recipe"]
    matched = best.get("matched_ingredients", [])
    missing = best.get("missing_ingredients", [])

    ing_lines: List[str] = []
    for ing in recipe.get("ingredients", []):
        name = str(ing.get("name") or "").strip()
        amount = format_ingredient_amount(ing.get("quantity"), ing.get("unit"))
        if name:
            ing_lines.append(f"- **{name}**: {amount}" if amount else f"- **{name}**")

    steps_md = _format_steps_markdown(recipe)
    owned_text = ", ".join(matched) if matched else (", ".join(user_pantry or []) or "Chưa xác định")
    missing_text = ", ".join(missing) if missing else "Không thiếu nguyên liệu nào"

    extra_names = [r["recipe"]["name"] for r in retrieved[1:3] if r.get("recipe", {}).get("name")]
    extra_section = ""
    if extra_names:
        extra_section = "\n\n### Gợi ý thêm\n" + "\n".join(f"- {n}" for n in extra_names)

    return (
        f"## 🍳 {recipe.get('name', 'Món gợi ý')}\n\n"
        f"**Mô tả ngắn:** {recipe.get('description') or 'Món ăn truyền thống phù hợp với nguyên liệu bạn đang có.'}\n\n"
        f"⏱️ Thời gian: **{recipe.get('cook_time_minutes', 30)} phút** • "
        f"🍽️ Khẩu phần: **{recipe.get('servings', 2)} người**\n\n"
        f"### Nguyên liệu\n"
        f"{chr(10).join(ing_lines) if ing_lines else '- (Đang cập nhật)'}\n\n"
        f"### Nguyên liệu bạn đã có / còn thiếu\n"
        f"- **Đã có:** {owned_text}\n"
        f"- **Còn thiếu:** {missing_text}\n\n"
        f"### Cách làm\n{steps_md}\n\n"
        f"### Mẹo nhỏ 👨‍🍳\n"
        f"- Nêm nếm lại gia vị ở bước cuối cho vừa khẩu vị gia đình.\n"
        f"- Có thể bấm trực tiếp vào thẻ công thức bên dưới để xem hướng dẫn từng bước chi tiết."
        f"{extra_section}"
    )


def _extract_suggested_recipe_cards(retrieved: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    cards: List[Dict[str, Any]] = []
    for item in retrieved[:5]:
        rec = item.get("recipe") or {}
        if not rec.get("name"):
            continue
        cards.append(
            {
                "id": rec.get("id", ""),
                "name": rec.get("name", ""),
                "image_url": rec.get("image_url", ""),
                "cook_time_minutes": rec.get("cook_time_minutes", 30),
                "difficulty": rec.get("difficulty", "medium"),
                "servings": rec.get("servings", 2),
                "matched_ingredients": item.get("matched_ingredients", []),
                "missing_ingredients": item.get("missing_ingredients", []),
                "combined_score": item.get("combined_score", 0.0),
            }
        )
    return cards


class ChatService:
    """Grounded RAG Conversational Assistant with session memory and SSE streaming."""

    def __init__(
        self,
        food_db: Optional[FoodDatabase] = None,
        llm_client: Optional[LLMClient] = None,
    ):
        settings = get_settings()
        self.food_db = food_db or get_food_database()
        self.retriever = HybridRetriever(self.food_db)
        self.llm_client = llm_client or get_llm_client()
        self.temperature = settings.chatbot_temperature
        self.max_tokens = settings.chatbot_max_tokens
        self.min_recipe_chars = settings.chatbot_min_recipe_chars
        self._conversations: Dict[str, Dict[str, Any]] = {}

    def _extract_ingredients(self, message: str) -> List[str]:
        mode = os.getenv("INGREDIENT_EXTRACTION_MODE", "hybrid").lower().strip()
        if mode == "rule":
            return extract_ingredients_rule(message)
        rule_items = extract_ingredients_rule(message)
        if rule_items or mode != "llm":
            return rule_items
        return []

    def _get_or_create_conversation(self, session_id: str, title: Optional[str] = None) -> Dict[str, Any]:
        if session_id not in self._conversations:
            now = datetime.now(timezone.utc).isoformat()
            self._conversations[session_id] = {
                "id": session_id,
                "title": (title or "Cuộc trò chuyện mới").strip(),
                "messages": [],
                "created_at": now,
                "updated_at": now,
            }
        return self._conversations[session_id]

    def _retrieve_for_turn(
        self,
        message: str,
        recipes: Optional[List[Dict[str, Any]]],
        user_pantry: Optional[List[str]],
    ) -> Tuple[bool, List[Dict[str, Any]], List[str]]:
        extracted = self._extract_ingredients(message)
        pantry_clean = [p.strip() for p in (user_pantry or []) if p and p.strip()]
        wants_recipe = _should_search_recipes(message) or bool(extracted) or (
            bool(pantry_clean) and ("tu lanh" in remove_accents(message) or "goi y" in remove_accents(message))
        )
        if not wants_recipe:
            return False, [], []

        combined_ings = list(dict.fromkeys([*extracted, *pantry_clean]))
        retrieved = self.retriever.retrieve(
            user_ingredients=combined_ings if combined_ings else None,
            query=message,
            top_k=5,
            recipes=recipes,
        )
        return True, retrieved, combined_ings

    def _build_llm_messages(
        self,
        conversation: Dict[str, Any],
        wants_recipe: bool,
        retrieved: List[Dict[str, Any]],
        user_pantry: Optional[List[str]],
    ) -> List[Dict[str, str]]:
        messages: List[Dict[str, str]] = [{"role": "system", "content": CHAT_SYSTEM_PROMPT}]
        if wants_recipe:
            messages.append({"role": "system", "content": CHAT_RECIPE_FORMAT_PROMPT})
        recipe_context = format_recipes_for_chat_context(retrieved)
        if recipe_context:
            messages.append(
                {
                    "role": "system",
                    "content": f"## CÔNG THỨC THAM KHẢO TỪ DATABASE:\n{recipe_context}",
                }
            )
        if user_pantry:
            messages.append(
                {
                    "role": "system",
                    "content": f"Nguyên liệu hiện có trong tủ bếp người dùng: {', '.join(user_pantry)}",
                }
            )
        for msg in conversation["messages"][-10:]:
            messages.append({"role": msg["role"], "content": msg["content"]})
        return messages

    def _build_general_fallback(self, message: str, user_pantry: Optional[List[str]]) -> str:
        if user_pantry:
            pantry_str = ", ".join(user_pantry[:8])
            return (
                f"Chào bạn! 👋 Trong tủ bếp của bạn hiện có: **{pantry_str}**.\n\n"
                "Hãy hỏi Opop ví dụ: *\"Trong tủ bếp nhà mình nấu được món gì ngon?\"* hoặc "
                "*\"Nhà còn trứng với cà chua, nấu gì bây giờ?\"* nhé!"
            )
        return (
            "Xin chào! 👋 Mình là **Opop** — trợ lý bếp núc của Bếp Quê.\n\n"
            "Mình có thể gợi ý món ngon từ **96 công thức truyền thống ĐBSCL** dựa trên nguyên liệu bạn đang có. "
            "Bạn hãy thử hỏi:\n"
            "- *\"Nhà còn thịt bò với hành tây, nấu gì ngon?\"*\n"
            "- *\"Chỉ mình món canh mát cho bữa trưa với!\"*\n"
            "- *\"Trong tủ bếp nhà mình nấu được món gì ngon?\"*"
        )

    def chat(
        self,
        session_id: str,
        message: str,
        recipes: Optional[List[Dict[str, Any]]] = None,
        user_pantry: Optional[List[str]] = None,
    ) -> Dict[str, Any]:
        conversation = self._get_or_create_conversation(session_id)
        now = datetime.now(timezone.utc).isoformat()
        user_msg = {"role": "user", "content": message, "timestamp": now}
        conversation["messages"].append(user_msg)

        wants_recipe, retrieved, active_ings = self._retrieve_for_turn(message, recipes, user_pantry)
        structured_md = _build_structured_recipe_markdown(retrieved, user_pantry) if retrieved else ""
        suggested_cards = _extract_suggested_recipe_cards(retrieved)

        assistant_content = ""
        used_fallback = False

        if self.llm_client.is_configured:
            llm_messages = self._build_llm_messages(conversation, wants_recipe, retrieved, user_pantry)
            try:
                assistant_content = self.llm_client.chat_completions(
                    llm_messages,
                    temperature=self.temperature,
                    max_tokens=self.max_tokens,
                )
                if wants_recipe and structured_md and len(assistant_content.strip()) < self.min_recipe_chars:
                    assistant_content = structured_md
                    used_fallback = True
            except Exception as exc:
                logger.warning("[ChatService] LLM call failed (%s); falling back to RAG template.", exc)
                assistant_content = structured_md or self._build_general_fallback(message, user_pantry)
                used_fallback = True
        else:
            assistant_content = structured_md or self._build_general_fallback(message, user_pantry)
            used_fallback = True

        reply_time = datetime.now(timezone.utc).isoformat()
        assistant_msg = {
            "role": "assistant",
            "content": assistant_content,
            "suggested_recipes": suggested_cards,
            "timestamp": reply_time,
        }
        conversation["messages"].append(assistant_msg)
        conversation["updated_at"] = reply_time

        return {
            "session_id": session_id,
            "user_message": user_msg,
            "assistant_message": assistant_msg,
            "suggested_recipes": suggested_cards,
            "metadata": {
                "recipes_searched": wants_recipe,
                "recipes_found": len(retrieved),
                "extracted_ingredients": active_ings,
                "model": self.llm_client.model,
                "provider": self.llm_client.provider,
                "used_structured_fallback": used_fallback,
            },
        }

    def stream_chat(
        self,
        session_id: str,
        message: str,
        recipes: Optional[List[Dict[str, Any]]] = None,
        user_pantry: Optional[List[str]] = None,
    ) -> Iterator[str]:
        conversation = self._get_or_create_conversation(session_id)
        now = datetime.now(timezone.utc).isoformat()
        conversation["messages"].append({"role": "user", "content": message, "timestamp": now})

        wants_recipe, retrieved, _ = self._retrieve_for_turn(message, recipes, user_pantry)
        structured_md = _build_structured_recipe_markdown(retrieved, user_pantry) if retrieved else ""
        suggested_cards = _extract_suggested_recipe_cards(retrieved)

        chunks: List[str] = []
        if self.llm_client.is_configured:
            llm_messages = self._build_llm_messages(conversation, wants_recipe, retrieved, user_pantry)
            try:
                for token in self.llm_client.chat_completions_stream(
                    llm_messages,
                    temperature=self.temperature,
                    max_tokens=self.max_tokens,
                ):
                    chunks.append(token)
                    yield token
            except Exception as exc:
                logger.warning("[ChatService] Stream LLM error (%s); streaming RAG fallback.", exc)
                fallback_text = structured_md or self._build_general_fallback(message, user_pantry)
                chunks.append(fallback_text)
                yield fallback_text
        else:
            fallback_text = structured_md or self._build_general_fallback(message, user_pantry)
            for line in fallback_text.splitlines(keepends=True):
                chunks.append(line)
                yield line

        reply_time = datetime.now(timezone.utc).isoformat()
        conversation["messages"].append(
            {
                "role": "assistant",
                "content": "".join(chunks).strip(),
                "suggested_recipes": suggested_cards,
                "timestamp": reply_time,
            }
        )
        conversation["updated_at"] = reply_time

    def create_session(self, title: Optional[str] = None, session_id: Optional[str] = None) -> Dict[str, Any]:
        sid = (session_id or "").strip() or str(uuid.uuid4())
        now = datetime.now(timezone.utc).isoformat()
        resolved_title = (title or "Cuộc trò chuyện mới").strip()
        self._conversations[sid] = {
            "id": sid,
            "title": resolved_title,
            "messages": [],
            "created_at": now,
            "updated_at": now,
        }
        return {
            "id": sid,
            "title": resolved_title,
            "created_at": now,
            "updated_at": now,
            "message_count": 0,
        }

    def list_sessions(self) -> List[Dict[str, Any]]:
        sessions = [
            {
                "id": sid,
                "title": conv.get("title", "Cuộc trò chuyện"),
                "created_at": conv.get("created_at"),
                "updated_at": conv.get("updated_at"),
                "message_count": len(conv.get("messages", [])),
            }
            for sid, conv in self._conversations.items()
        ]
        sessions.sort(key=lambda x: str(x.get("updated_at") or ""), reverse=True)
        return sessions

    def get_messages(self, session_id: str) -> Optional[List[Dict[str, Any]]]:
        conv = self._conversations.get(session_id)
        if conv is None:
            return None
        return list(conv.get("messages", []))

    def delete_session(self, session_id: str) -> bool:
        return self._conversations.pop(session_id, None) is not None


_chat_service: Optional[ChatService] = None


def get_chat_service() -> ChatService:
    global _chat_service
    if _chat_service is None:
        _chat_service = ChatService()
    return _chat_service


def reset_chat_service() -> None:
    global _chat_service
    _chat_service = None
