"""
Bảng ánh xạ 32 lớp nguyên liệu tiếng Anh (từ mô hình AI) sang tên tiếng Việt chuẩn trong cơ sở dữ liệu Bếp Quê.

Canonical class mapping for the 32-class NCKH Vietnamese ingredient dataset (TSV2026-122).

Vietnamese display labels match `backend_recomendation_system/database/init_database.sql`
1-to-1 so Spring Boot `ScanServiceImpl` achieves deterministic ingredient resolution.
"""

from __future__ import annotations

from typing import Dict, List

INGREDIENT_CLASSES_EN: List[str] = [
    "beef",
    "bellpepper",
    "bittergourd",
    "bottlegourd",
    "broccoli",
    "cabbage",
    "carrot",
    "cauliflower",
    "chayote",
    "chicken",
    "chickenegg",
    "chickenleg",
    "chickenwin",
    "corn",
    "cucumber",
    "duckegg",
    "eggplant",
    "garlic",
    "ginger",
    "jicama",
    "okra",
    "onion",
    "pork",
    "potato",
    "pumpkin",
    "radish",
    "scallion",
    "shrimp",
    "spongegourd",
    "sweetpotato",
    "tofu",
    "tomato",
]

# Aligned 1-to-1 with `ingredients.name` in backend `init_database.sql`
EN_TO_VI_MAPPING: Dict[str, str] = {
    "beef": "Thịt bò",
    "bellpepper": "Ớt chuông",
    "bittergourd": "Mướp đắng",
    "bottlegourd": "Bí đao",
    "broccoli": "Bông cải xanh",
    "cabbage": "Bắp cải",
    "carrot": "Cà rốt",
    "cauliflower": "Súp lơ",
    "chayote": "Su su",
    "chicken": "Thịt gà",
    "chickenegg": "Trứng gà",
    "chickenleg": "Đùi gà",
    "chickenwin": "Cánh gà",
    "chickenwing": "Cánh gà",
    "corn": "Ngô",
    "cucumber": "Dưa chuột",
    "duckegg": "Trứng vịt",
    "eggplant": "Cà tím",
    "garlic": "Tỏi",
    "ginger": "Gừng",
    "jicama": "Củ đậu",
    "okra": "Đậu bắp",
    "onion": "Hành tây",
    "pork": "Thịt lợn",
    "potato": "Khoai tây",
    "pumpkin": "Bí đỏ",
    "radish": "Củ cải",
    "scallion": "Hành lá",
    "shrimp": "Tôm",
    "spongegourd": "Mướp hương",
    "sweetpotato": "Khoai lang",
    "tofu": "Đậu phụ",
    "tomato": "Cà chua",
    # Extended aliases for broader YOLO checkpoints (e.g., 38-class models)
    "apple": "Táo",
    "banana": "Chuối",
    "beetroot": "Củ dền",
    "chilli": "Ớt",
    "chili": "Ớt",
    "lettuce": "Xà lách",
    "pineapple": "Dứa",
    "watermelon": "Dưa hấu",
    "egg": "Trứng gà",
    "greenonion": "Hành lá",
    "springonion": "Hành lá",
    "bitter_gourd": "Mướp đắng",
    "bottle_gourd": "Bí đao",
    "sponge_gourd": "Mướp hương",
    "sweet_potato": "Khoai lang",
    "bell_pepper": "Ớt chuông",
}

_NORMALIZED_MAPPING: Dict[str, str] = {
    key.lower().replace("_", "").replace("-", "").replace(" ", ""): value
    for key, value in EN_TO_VI_MAPPING.items()
}


def translate_label(label: str) -> str:
    """Translate an English detector class label to the canonical Vietnamese ingredient name."""
    if not label:
        return ""
    clean = label.lower().strip().replace(" ", "").replace("_", "").replace("-", "")
    if clean in _NORMALIZED_MAPPING:
        return _NORMALIZED_MAPPING[clean]
    return EN_TO_VI_MAPPING.get(label.lower().strip(), label.strip())
