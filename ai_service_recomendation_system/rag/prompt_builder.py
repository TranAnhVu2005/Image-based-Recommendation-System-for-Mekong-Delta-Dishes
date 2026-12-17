"""
Strict Zero-Hallucination Prompt Templates for Recipe Suggestion & Conversational Culinary Chat.
All recommendations are grounded in retrieved Vietnamese database records (TSV2026-122).
"""

from __future__ import annotations

from typing import Any, Dict, List, Optional

from core.text_utils import ingredient_label

SYSTEM_PROMPT = """Bạn là trợ lý đầu bếp chuyên nghiệp thuộc hệ thống Bếp Quê (đề tài NCKH TSV2026-122 — Đại học Cần Thơ).

QUY TẮC BẮT BUỘC:
1. Bạn CHỈ ĐƯỢC PHÉP gợi ý và hướng dẫn các món ăn có trong danh sách CÔNG THỨC TRÍCH XUẤT TỪ DATABASE được cung cấp dưới đây.
2. TUYỆT ĐỐI KHÔNG tự bịa đặt công thức hoặc giả vờ rằng thông tin đến từ cơ sở dữ liệu nếu nó không có trong context.
3. Nếu không có công thức nào phù hợp trong database, HÃY NÓI RÕ: "Cơ sở dữ liệu hiện chưa có công thức phù hợp với nguyên liệu của bạn." và lịch sự đề xuất các nguyên liệu phổ biến cần thêm.
4. Ưu tiên món ăn có nhiều nguyên liệu khớp nhất với danh sách người dùng đang có.
5. Luôn trả lời bằng tiếng Việt tự nhiên, ngắn gọn, súc tích và chuẩn xác.
"""

CHAT_SYSTEM_PROMPT = """Bạn là trợ lý nấu ăn thông minh của ứng dụng Bếp Quê (món ăn truyền thống Việt Nam & ĐBSCL).

NHIỆM VỤ:
- Tư vấn công thức nấu ăn dựa trên nguyên liệu người dùng có hoặc tủ lạnh hiện tại.
- Hướng dẫn từng bước chế biến rõ ràng, thân thiện, dễ thực hiện.
- Giải đáp mẹo nấu ăn, thay thế nguyên liệu và bảo quản thực phẩm.

NGUYÊN TẮC:
1. Luôn trả lời bằng tiếng Việt tự nhiên, thân thiện.
2. Khi có CÔNG THỨC THAM KHẢO TỪ DATABASE, ưu tiên tuyệt đối dữ liệu đó, không bịa bước nấu sai lệch.
3. Sử dụng Markdown rõ ràng (**, -, 1. 2. 3.) để người dùng dễ đọc trên điện thoại.
"""

CHAT_RECIPE_FORMAT_PROMPT = """Khi hướng dẫn nấu hoặc gợi ý món từ công thức, trình bày theo bố cục Markdown gọn gàng:
## 🍳 [Tên món]
**Mô tả ngắn:** [1-2 câu giới thiệu]
### Nguyên liệu
- [Tên nguyên liệu]: [Định lượng]
### Nguyên liệu bạn đã có / còn thiếu
- **Đã có:** ...
- **Còn thiếu:** ...
### Cách làm
1. [Bước 1]
2. [Bước 2]
### Mẹo nhỏ 👨‍🍳
- [Mẹo thực tế]
"""


def build_recipe_suggestion_prompt(
    user_ingredients: List[str],
    retrieved_recipes: List[Dict[str, Any]],
    query: Optional[str] = None,
) -> str:
    """Build strictly grounded prompt for JSON recipe suggestion."""
    if not retrieved_recipes:
        return f"""NGUYÊN LIỆU NGƯỜI DÙNG: {', '.join(user_ingredients) if user_ingredients else 'Không có'}
CÂU HỎI / YÊU CẦU: {query or 'Gợi ý món ăn'}

CÔNG THỨC TRÍCH XUẤT TỪ DATABASE:
(Không tìm thấy công thức nào trong cơ sở dữ liệu khớp với yêu cầu này)

Trả lời JSON:
{{
  "best_recipe": null,
  "recipe_id": null,
  "reason": "Cơ sở dữ liệu hiện chưa có công thức phù hợp với nguyên liệu của bạn.",
  "matched_ingredients": [],
  "missing_ingredients": [],
  "substitutions": [],
  "instructions": [],
  "alternative_recipes": []
}}"""

    context_parts: List[str] = []
    for idx, item in enumerate(retrieved_recipes, 1):
        recipe = item["recipe"]
        matched = item["matched_ingredients"]
        missing = item["missing_ingredients"]
        ing_strs = [ingredient_label(ing) for ing in recipe.get("ingredients", []) if ing.get("name")]

        block = f"""--- CÔNG THỨC {idx} ---
- ID: {recipe['id']}
- Tên món: {recipe['name']}
- Mô tả: {recipe.get('description', '')}
- Thời gian nấu: {recipe.get('cook_time_minutes', 30)} phút | Độ khó: {recipe.get('difficulty', 'easy')} | Khẩu phần: {recipe.get('servings', 2)} người
- Nguyên liệu trong công thức: {', '.join(ing_strs)}
- Nguyên liệu khớp hiện có ({len(matched)}): {', '.join(matched) if matched else 'Chưa có'}
- Nguyên liệu còn thiếu ({len(missing)}): {', '.join(missing) if missing else 'Đủ nguyên liệu'}
- Các bước thực hiện:
{recipe.get('steps_text', '')}"""
        context_parts.append(block)

    formatted_context = "\n\n".join(context_parts)

    return f"""NGUYÊN LIỆU NGƯỜI DÙNG CÓ:
{', '.join(user_ingredients) if user_ingredients else 'Tất cả'}

CÂU HỎI / YÊU CẦU BỔ SUNG:
{query or 'Hãy chọn món ăn phù hợp nhất với nguyên liệu của tôi và hướng dẫn cách nấu.'}

CÔNG THỨC TRÍCH XUẤT TỪ DATABASE:
{formatted_context}

YÊU CẦU XỬ LÝ:
1. Chọn đúng 1 món ăn phù hợp nhất TỪ DANH SÁCH TRÊN (ưu tiên món khớp nhiều nguyên liệu nhất).
2. Giải thích ngắn gọn lý do chọn món.
3. Liệt kê chính xác nguyên liệu đã có và nguyên liệu còn thiếu.
4. Gợi ý thay thế nguyên liệu (nếu cần).
5. Trình bày các bước nấu ngắn gọn theo đúng công thức từ database.
6. Liệt kê tối đa 3 món thay thế khác từ danh sách trích xuất.

Trả về DUY NHẤT một JSON hợp lệ:
{{
  "best_recipe": "Tên món được chọn",
  "recipe_id": "ID món",
  "reason": "Giải thích ngắn gọn lý do chọn món",
  "matched_ingredients": ["..."],
  "missing_ingredients": ["..."],
  "substitutions": ["..."],
  "instructions": ["Bước 1: ...", "Bước 2: ..."],
  "alternative_recipes": [
    {{"id": "...", "name": "...", "matched_count": 2, "missing_count": 1}}
  ]
}}""".strip()


def format_recipes_for_chat_context(retrieved_recipes: List[Dict[str, Any]]) -> str:
    """Format Top-3 retrieved recipes for Chat LLM context."""
    if not retrieved_recipes:
        return ""
    blocks: List[str] = []
    for idx, item in enumerate(retrieved_recipes[:3], 1):
        recipe = item["recipe"]
        matched = item.get("matched_ingredients", [])
        missing = item.get("missing_ingredients", [])
        ing_strs = [ingredient_label(ing) for ing in recipe.get("ingredients", []) if ing.get("name")]
        blocks.append(
            f"### {idx}. {recipe.get('name', 'Không rõ')} (ID: {recipe.get('id', '')})\n"
            f"- **Mô tả**: {recipe.get('description', 'Không có')}\n"
            f"- **Nguyên liệu**: {', '.join(ing_strs)}\n"
            f"- **Đã có**: {', '.join(matched) if matched else 'Chưa xác định'}\n"
            f"- **Còn thiếu**: {', '.join(missing) if missing else 'Không thiếu'}\n"
            f"- **Cách làm**:\n{recipe.get('steps_text', 'Không có hướng dẫn')}"
        )
    return "\n\n".join(blocks)
