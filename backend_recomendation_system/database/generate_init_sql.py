#!/usr/bin/env python3
"""
Generate a complete, clean, end-to-end MySQL/MariaDB initialization script
(`init_database.sql`) from `database/data_book.json` and verify recipe images
in `static/images/`.

Usage (from repo root or backend_recomendation_system/):
    python backend_recomendation_system/database/generate_init_sql.py
"""

from __future__ import annotations

import json
import re
import sys
import unicodedata
from collections import OrderedDict
from datetime import datetime, timedelta
from pathlib import Path
from typing import Any

SCRIPT_DIR = Path(__file__).resolve().parent
BACKEND_DIR = SCRIPT_DIR.parent
DATA_BOOK_PATH = SCRIPT_DIR / "data_book.json"
IMAGES_DIR = BACKEND_DIR / "static" / "images"
OUTPUT_SQL_PATH = SCRIPT_DIR / "init_database.sql"

CATEGORIES = [
    ("c1", "thit-ca", "Thịt cá", "🍗", 1),
    ("c2", "trung-sua", "Trứng sữa", "🥚", 2),
    ("c3", "rau-cu", "Rau củ", "🥬", 3),
    ("c4", "tinh-bot", "Tinh bột", "🍚", 4),
    ("c5", "gia-vi", "Gia vị", "🧂", 5),
]

CATEGORY_ICONS = {
    "c1": "🍗",
    "c2": "🥚",
    "c3": "🥬",
    "c4": "🍚",
    "c5": "🧂",
}

# Icon emoji riêng theo từng nguyên liệu (1 codepoint Unicode chuẩn <= 12.0, hiển thị tốt trên mọi nền tảng)
INGREDIENT_ICONS: dict[str, str] = {
    "Thịt bò": "🥩",
    "Thịt lợn": "🥩",
    "Thịt gà": "🍗",
    "Đùi gà": "🍗",
    "Cánh gà": "🍗",
    "Tôm": "🦐",
    "Trứng gà": "🥚",
    "Trứng vịt": "🥚",
    "Cà chua": "🍅",
    "Cà rốt": "🥕",
    "Bông cải xanh": "🥦",
    "Súp lơ": "🥦",
    "Hành tây": "🧅",
    "Hành khô": "🧅",
    "Tỏi": "🧄",
    "Ngô": "🌽",
    "Dưa chuột": "🥒",
    "Mướp đắng": "🥒",
    "Mướp hương": "🥒",
    "Bí đao": "🥒",
    "Đậu bắp": "🥒",
    "Cà tím": "🍆",
    "Ớt chuông": "🌶",
    "Khoai tây": "🥔",
    "Khoai lang": "🍠",
    "Bí đỏ": "🎃",
    "Bắp cải": "🥬",
    "Su su": "🥬",
    "Đậu phụ": "🥬",
    "Hành lá": "🌿",
    "Gừng": "🌿",
    "Củ cải": "🌱",
    "Củ đậu": "🌱",
    "Bột mì": "🌾",
    "Rượu vang đỏ": "🍷",
    "Mỡ nước": "🧈",
    "Dầu ăn": "🍾",
    "Nước mắm": "🍾",
    "Xì dầu": "🍾",
    "Giấm": "🍾",
    "Nước hàng": "🍯",
    "Mắm tôm": "🦐",
    "Muối": "🧂",
    "Đường": "🧂",
    "Hạt tiêu": "🧂",
    "Mì chính": "🧂",
    "Hạt nêm": "🧂",
}

# Mapping đầy đủ 32 lớp RF-DETR-Medium v5 (tiếng Anh) + đồng nghĩa vùng miền Nam Bộ
INGREDIENT_ALIASES: dict[str, list[str]] = {
    "Thịt bò": ["beef", "bo", "bò", "thit bo"],
    "Ớt chuông": ["bellpepper", "bell pepper", "ot da lat", "ớt đà lạt", "ot ngot", "ớt ngọt"],
    "Mướp đắng": ["bittergourd", "bitter gourd", "kho qua", "khổ qua"],
    "Bí đao": ["bottlegourd", "bottle gourd", "bi xanh", "bí xanh", "bau", "bầu"],
    "Bông cải xanh": ["broccoli", "sup lo xanh", "súp lơ xanh"],
    "Bắp cải": ["cabbage", "cai bap", "cải bắp"],
    "Cà rốt": ["carrot"],
    "Súp lơ": ["cauliflower", "sup lo trang", "súp lơ trắng", "bong cai trang", "bông cải trắng"],
    "Su su": ["chayote"],
    "Thịt gà": ["chicken", "ga", "gà"],
    "Trứng gà": ["chickenegg", "chicken egg", "egg", "trung", "trứng"],
    "Đùi gà": ["chickenleg", "chicken leg", "chicken drumstick"],
    "Cánh gà": ["chickenwin", "chickenwing", "chicken wing"],
    "Ngô": ["corn", "bap", "bắp", "bap ngo", "bắp ngô"],
    "Dưa chuột": ["cucumber", "dua leo", "dưa leo"],
    "Trứng vịt": ["duckegg", "duck egg"],
    "Cà tím": ["eggplant", "aubergine"],
    "Tỏi": ["garlic"],
    "Gừng": ["ginger"],
    "Củ đậu": ["jicama", "cu san", "củ sắn", "san nuoc", "sắn nước"],
    "Đậu bắp": ["okra"],
    "Hành tây": ["onion"],
    "Thịt lợn": ["pork", "thit heo", "thịt heo", "suon heo", "sườn heo", "ba chi", "ba chỉ"],
    "Khoai tây": ["potato"],
    "Bí đỏ": ["pumpkin", "bi ngo", "bí ngô"],
    "Củ cải": ["radish", "daikon", "cu cai trang", "củ cải trắng"],
    "Hành lá": ["scallion", "green onion", "spring onion", "hanh hoa", "hành hoa", "he", "hẹ"],
    "Tôm": ["shrimp", "prawn", "tom tuoi", "tôm tươi"],
    "Mướp hương": ["spongegourd", "sponge gourd", "loofah", "muop", "mướp"],
    "Khoai lang": ["sweetpotato", "sweet potato"],
    "Đậu phụ": ["tofu", "dau hu", "đậu hũ", "tau hu", "tàu hũ"],
    "Cà chua": ["tomato"],
    # Nguyên liệu bổ trợ & gia vị phổ biến
    "Hành khô": ["shallot", "hanh tim", "hành tím"],
    "Nước mắm": ["fish sauce"],
    "Muối": ["salt"],
    "Đường": ["sugar"],
    "Hạt tiêu": ["pepper", "black pepper", "tieu", "tiêu"],
    "Dầu ăn": ["cooking oil", "oil"],
    "Mỡ nước": ["lard", "mo heo", "mỡ heo"],
    "Mì chính": ["msg", "bot ngot", "bột ngọt"],
    "Hạt nêm": ["seasoning powder"],
    "Xì dầu": ["soy sauce", "nuoc tuong", "nước tương"],
    "Giấm": ["vinegar", "dam", "dấm"],
    "Bột mì": ["flour", "wheat flour"],
    "Rượu vang đỏ": ["red wine"],
    "Nước hàng": ["caramel sauce", "nuoc mau", "nước màu"],
    "Mắm tôm": ["shrimp paste"],
}

POPULAR_INGREDIENTS: set[str] = {
    "Thịt bò",
    "Thịt lợn",
    "Thịt gà",
    "Tôm",
    "Trứng gà",
    "Cà chua",
    "Hành lá",
    "Tỏi",
    "Cà rốt",
    "Bắp cải",
    "Đậu phụ",
    "Mướp đắng",
}

FEATURED_RECIPE_NAMES: set[str] = {
    "Thịt bò nấu sốt vang",
    "Thịt lợn kho tiêu",
    "Canh mây cà chua",
    "Canh mướp hương nấu tôm",
    "Sườn xào chua ngọt",
    "Thịt lợn kho nước dừa",
    "Gà rang gừng",
    "Cà tím nướng mỡ hành",
}

OCR_FIXES: list[tuple[str, str]] = [
    ("mïìm", "mềm"),
    ("sùn chắc", "săn chắc"),
    ("chùn giòn", "chín giòn"),
    ("Tôm suá", "Tôm sú"),
    ("(suá)", "(sú)"),
    ("taâu huä ky", "tàu hũ ky"),
    ("(ûác)", "(ức)"),
    ("cuả", "củ"),
    ("vửa ăn", "vừa ăn"),
    ("Giaã", "Giã"),
    ("giaã", "giã"),
    ("bột mỳ", "bột mì"),
    ("Bột mỳ", "Bột mì"),
]

# Thời gian nấu ước lượng (phút) khi data_book.json để cook_time_minutes = null
COOK_TIME_BY_DIFFICULTY_TAG: dict[tuple[str, str], int] = {
    ("easy", "Món luộc"): 15,
    ("easy", "Món nộm"): 15,
    ("easy", "Món cuốn"): 15,
    ("easy", "Món muối"): 15,
    ("easy", "Món xào"): 15,
    ("easy", "Món chay"): 15,
    ("easy", "Canh"): 20,
    ("easy", "Món chiên"): 20,
    ("easy", "Món mặn"): 20,
    ("easy", "Món chính"): 20,
    ("easy", "Món nướng"): 20,
    ("easy", "Món hấp"): 25,
    ("easy", "Món kho"): 30,
    ("medium", "Món xào"): 25,
    ("medium", "Món chiên"): 25,
    ("medium", "Canh"): 25,
    ("medium", "Món mặn"): 30,
    ("medium", "Món chính"): 30,
    ("medium", "Món hấp"): 30,
    ("medium", "Món kho"): 40,
    ("medium", "Món hầm"): 45,
    ("hard", "Món hấp"): 50,
    ("hard", "Món mặn"): 45,
    ("hard", "Món kho"): 50,
    ("hard", "Món hầm"): 60,
}

DEFAULT_COOK_TIME_BY_DIFFICULTY: dict[str, int] = {
    "easy": 20,
    "medium": 30,
    "hard": 45,
}


def clean_text(value: str | None) -> str | None:
    if value is None:
        return None
    text = unicodedata.normalize("NFC", value).strip()
    for bad, good in OCR_FIXES:
        text = text.replace(bad, good)
    # Chuẩn hóa chính tả "dấm" -> "giấm" theo ranh giới từ (tránh thay nhầm từ khác)
    text = re.sub(r"\bdấm\b", "giấm", text)
    text = re.sub(r"\bDấm\b", "Giấm", text)
    return text


def infer_cook_time_minutes(raw_value: Any, difficulty: str, diet_tags: list[str]) -> int:
    if raw_value is not None:
        parsed = int(raw_value)
        if parsed > 0:
            return parsed
    for tag in diet_tags:
        if (difficulty, tag) in COOK_TIME_BY_DIFFICULTY_TAG:
            return COOK_TIME_BY_DIFFICULTY_TAG[(difficulty, tag)]
    return DEFAULT_COOK_TIME_BY_DIFFICULTY.get(difficulty, 30)


def slugify_filename(name: str) -> str:
    text = unicodedata.normalize("NFC", name).strip().lower()
    text = text.replace("đ", "d")
    text = unicodedata.normalize("NFD", text)
    text = "".join(ch for ch in text if unicodedata.category(ch) != "Mn")
    text = re.sub(r"[^a-z0-9]+", "_", text).strip("_")
    return text


def sql_str(value: str | None) -> str:
    if value is None:
        return "NULL"
    escaped = (
        value.replace("\\", "\\\\")
        .replace("'", "''")
        .replace("\r", "\\r")
        .replace("\n", "\\n")
    )
    return f"'{escaped}'"


def sql_int(value: int | None) -> str:
    return "NULL" if value is None else str(int(value))


def sql_bool(value: bool) -> str:
    return "1" if value else "0"


def sql_json(value: Any) -> str:
    return sql_str(json.dumps(value, ensure_ascii=False))


def build_schema_sql() -> list[str]:
    return [
        "-- =============================================================================",
        "-- TSV2026-122 — Script khởi tạo Cơ sở dữ liệu hoàn chỉnh (MySQL 8 / MariaDB)",
        f"-- Sinh tự động từ: database/data_book.json ({datetime.now().strftime('%Y-%m-%d %H:%M:%S')})",
        "-- Tương thích 100% với Spring Boot JPA Entities (spring.jpa.hibernate.ddl-auto=validate)",
        "-- =============================================================================",
        "",
        "CREATE DATABASE IF NOT EXISTS `nckh`",
        "  CHARACTER SET utf8mb4",
        "  COLLATE utf8mb4_unicode_ci;",
        "",
        "USE `nckh`;",
        "",
        "SET NAMES utf8mb4;",
        "SET time_zone = '+07:00';",
        "SET SQL_MODE = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION';",
        "SET FOREIGN_KEY_CHECKS = 0;",
        "",
        "-- -----------------------------------------------------------------------------",
        "-- 1. Xóa bảng cũ theo thứ tự phụ thuộc khóa ngoại",
        "-- -----------------------------------------------------------------------------",
        "DROP TABLE IF EXISTS `recipe_steps`;",
        "DROP TABLE IF EXISTS `recipe_ingredients`;",
        "DROP TABLE IF EXISTS `pantry_items`;",
        "DROP TABLE IF EXISTS `scan_sessions`;",
        "DROP TABLE IF EXISTS `recipes`;",
        "DROP TABLE IF EXISTS `ingredients`;",
        "DROP TABLE IF EXISTS `ingredient_categories`;",
        "",
        "-- -----------------------------------------------------------------------------",
        "-- 2. Khởi tạo cấu trúc 7 bảng chuẩn hóa (InnoDB, utf8mb4, composite indexes)",
        "-- -----------------------------------------------------------------------------",
        "CREATE TABLE `ingredient_categories` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `slug` VARCHAR(50) NOT NULL,",
        "  `name` VARCHAR(100) NOT NULL,",
        "  `icon` VARCHAR(10) DEFAULT NULL,",
        "  `sort_order` INT NOT NULL DEFAULT 0,",
        "  PRIMARY KEY (`id`),",
        "  UNIQUE KEY `uq_ingredient_categories_slug` (`slug`),",
        "  KEY `ix_ingredient_categories_sort_order` (`sort_order`),",
        "  CONSTRAINT `chk_ingredient_categories_sort_order` CHECK (`sort_order` >= 0)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "CREATE TABLE `ingredients` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `name` VARCHAR(100) NOT NULL,",
        "  `icon` VARCHAR(10) NOT NULL,",
        "  `category_id` VARCHAR(36) NOT NULL,",
        "  `image_url` TEXT DEFAULT NULL,",
        "  `is_popular` TINYINT(1) NOT NULL DEFAULT 0,",
        "  `aliases` LONGTEXT DEFAULT NULL CHECK (`aliases` IS NULL OR JSON_VALID(`aliases`)),",
        "  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,",
        "  PRIMARY KEY (`id`),",
        "  UNIQUE KEY `uq_ingredients_name` (`name`),",
        "  KEY `ix_ingredients_category_name` (`category_id`, `name`),",
        "  KEY `ix_ingredients_popular_category` (`is_popular`, `category_id`),",
        "  CONSTRAINT `fk_ingredients_category`",
        "    FOREIGN KEY (`category_id`) REFERENCES `ingredient_categories` (`id`)",
        "    ON DELETE RESTRICT ON UPDATE CASCADE",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "CREATE TABLE `recipes` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `name` VARCHAR(200) NOT NULL,",
        "  `description` TEXT NOT NULL,",
        "  `image_url` TEXT NOT NULL,",
        "  `cook_time_minutes` INT NOT NULL,",
        "  `difficulty` VARCHAR(20) NOT NULL,",
        "  `servings` INT NOT NULL DEFAULT 2,",
        "  `cuisine_type` VARCHAR(50) DEFAULT NULL,",
        "  `diet_tags` LONGTEXT DEFAULT NULL CHECK (`diet_tags` IS NULL OR JSON_VALID(`diet_tags`)),",
        "  `source` TEXT DEFAULT NULL,",
        "  `is_featured` TINYINT(1) NOT NULL DEFAULT 0,",
        "  `total_favorites` INT NOT NULL DEFAULT 0,",
        "  `total_views` INT NOT NULL DEFAULT 0,",
        "  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,",
        "  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,",
        "  PRIMARY KEY (`id`),",
        "  KEY `ix_recipes_name` (`name`),",
        "  KEY `ix_recipes_created_at` (`created_at`),",
        "  KEY `ix_recipes_featured_difficulty` (`is_featured`, `difficulty`),",
        "  KEY `ix_recipes_difficulty` (`difficulty`),",
        "  KEY `ix_recipes_cook_time` (`cook_time_minutes`),",
        "  CONSTRAINT `chk_recipes_cook_time` CHECK (`cook_time_minutes` > 0),",
        "  CONSTRAINT `chk_recipes_servings` CHECK (`servings` > 0),",
        "  CONSTRAINT `chk_recipes_total_favorites` CHECK (`total_favorites` >= 0),",
        "  CONSTRAINT `chk_recipes_total_views` CHECK (`total_views` >= 0)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "CREATE TABLE `recipe_ingredients` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `recipe_id` VARCHAR(36) NOT NULL,",
        "  `ingredient_id` VARCHAR(36) DEFAULT NULL,",
        "  `quantity` VARCHAR(50) NOT NULL DEFAULT '',",
        "  `unit` VARCHAR(50) NOT NULL DEFAULT '',",
        "  `is_optional` TINYINT(1) NOT NULL DEFAULT 0,",
        "  `sort_order` INT NOT NULL DEFAULT 0,",
        "  PRIMARY KEY (`id`),",
        "  KEY `ix_recipe_ingredients_recipe_sort` (`recipe_id`, `sort_order`),",
        "  KEY `ix_recipe_ingredients_ingredient_recipe` (`ingredient_id`, `recipe_id`),",
        "  CONSTRAINT `fk_recipe_ingredients_recipe`",
        "    FOREIGN KEY (`recipe_id`) REFERENCES `recipes` (`id`)",
        "    ON DELETE CASCADE ON UPDATE CASCADE,",
        "  CONSTRAINT `fk_recipe_ingredients_ingredient`",
        "    FOREIGN KEY (`ingredient_id`) REFERENCES `ingredients` (`id`)",
        "    ON DELETE SET NULL ON UPDATE CASCADE,",
        "  CONSTRAINT `chk_recipe_ingredients_sort_order` CHECK (`sort_order` >= 0)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "CREATE TABLE `recipe_steps` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `recipe_id` VARCHAR(36) NOT NULL,",
        "  `step_number` INT NOT NULL,",
        "  `title` VARCHAR(200) DEFAULT NULL,",
        "  `description` TEXT NOT NULL,",
        "  `image_url` TEXT DEFAULT NULL,",
        "  `duration_minutes` INT DEFAULT NULL,",
        "  `tip` TEXT DEFAULT NULL,",
        "  PRIMARY KEY (`id`),",
        "  UNIQUE KEY `uq_recipe_steps_recipe_step` (`recipe_id`, `step_number`),",
        "  CONSTRAINT `fk_recipe_steps_recipe`",
        "    FOREIGN KEY (`recipe_id`) REFERENCES `recipes` (`id`)",
        "    ON DELETE CASCADE ON UPDATE CASCADE,",
        "  CONSTRAINT `chk_recipe_steps_step_number` CHECK (`step_number` > 0),",
        "  CONSTRAINT `chk_recipe_steps_duration` CHECK (`duration_minutes` IS NULL OR `duration_minutes` >= 0)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "CREATE TABLE `pantry_items` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `user_id` VARCHAR(64) NOT NULL,",
        "  `ingredient_id` VARCHAR(36) NOT NULL,",
        "  `quantity` VARCHAR(50) NOT NULL,",
        "  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,",
        "  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,",
        "  PRIMARY KEY (`id`),",
        "  UNIQUE KEY `uq_pantry_user_ingredient` (`user_id`, `ingredient_id`),",
        "  KEY `ix_pantry_items_user_created` (`user_id`, `created_at`),",
        "  KEY `ix_pantry_items_ingredient_id` (`ingredient_id`),",
        "  CONSTRAINT `fk_pantry_items_ingredient`",
        "    FOREIGN KEY (`ingredient_id`) REFERENCES `ingredients` (`id`)",
        "    ON DELETE CASCADE ON UPDATE CASCADE",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "CREATE TABLE `scan_sessions` (",
        "  `id` VARCHAR(36) NOT NULL,",
        "  `user_id` VARCHAR(64) NOT NULL,",
        "  `image_name` VARCHAR(255) NOT NULL,",
        "  `vision_provider` VARCHAR(50) NOT NULL DEFAULT 'food_ai_service',",
        "  `raw_detections` LONGTEXT NOT NULL CHECK (JSON_VALID(`raw_detections`)),",
        "  `matched_ingredients` LONGTEXT NOT NULL CHECK (JSON_VALID(`matched_ingredients`)),",
        "  `ai_suggestion` LONGTEXT DEFAULT NULL CHECK (`ai_suggestion` IS NULL OR JSON_VALID(`ai_suggestion`)),",
        "  `recipe_suggestion` LONGTEXT DEFAULT NULL CHECK (`recipe_suggestion` IS NULL OR JSON_VALID(`recipe_suggestion`)),",
        "  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,",
        "  PRIMARY KEY (`id`),",
        "  KEY `ix_scan_sessions_user_created` (`user_id`, `created_at`)",
        ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;",
        "",
        "-- Bật lại kiểm tra khóa ngoại trước khi nạp dữ liệu để MySQL xác thực 100% quan hệ FK",
        "SET FOREIGN_KEY_CHECKS = 1;",
        "",
    ]


def main() -> int:
    if not DATA_BOOK_PATH.is_file():
        print(f"ERROR: Không tìm thấy {DATA_BOOK_PATH}", file=sys.stderr)
        return 1

    recipes_raw: list[dict[str, Any]] = json.loads(DATA_BOOK_PATH.read_text(encoding="utf-8"))
    available_images = {p.name for p in IMAGES_DIR.glob("*") if p.is_file()} if IMAGES_DIR.is_dir() else set()

    # 1. Trích xuất danh sách nguyên liệu duy nhất theo thứ tự xuất hiện
    ingredients_map: OrderedDict[str, dict[str, Any]] = OrderedDict()
    missing_images: list[str] = []

    for recipe in recipes_raw:
        img_url = (recipe.get("image_url") or "").strip().replace("\\", "/")
        img_name = Path(img_url).name
        if available_images and img_name not in available_images:
            missing_images.append(f"{recipe.get('name')} -> {img_url}")

        for item in recipe.get("ingredients", []):
            ing_name = clean_text(item.get("name")) or ""
            if not ing_name:
                continue
            if ing_name not in ingredients_map:
                idx = len(ingredients_map) + 1
                cat_id = (item.get("category_id") or "c5").strip()
                if cat_id not in CATEGORY_ICONS:
                    cat_id = "c5"
                candidate_img = f"{slugify_filename(ing_name)}.jpg"
                ingredients_map[ing_name] = {
                    "id": f"ing-book-{idx:04d}",
                    "name": ing_name,
                    "icon": INGREDIENT_ICONS.get(ing_name, CATEGORY_ICONS[cat_id]),
                    "category_id": cat_id,
                    "image_url": f"images/{candidate_img}" if candidate_img in available_images else None,
                    "is_popular": ing_name in POPULAR_INGREDIENTS,
                    "aliases": INGREDIENT_ALIASES.get(ing_name, []),
                }

    if missing_images:
        print("WARNING: Một số món ăn thiếu ảnh trong static/images/:", file=sys.stderr)
        for m in missing_images:
            print(f"  - {m}", file=sys.stderr)

    lines: list[str] = build_schema_sql()
    base_seed_dt = datetime(2026, 6, 27, 15, 0, 0)

    lines.append("START TRANSACTION;")
    lines.append("")

    # 3. Seed ingredient_categories
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(f"-- 3. Nạp dữ liệu mẫu: ingredient_categories ({len(CATEGORIES)} danh mục)")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append("INSERT INTO `ingredient_categories` (`id`, `slug`, `name`, `icon`, `sort_order`) VALUES")
    cat_rows = [
        f"  ({sql_str(cid)}, {sql_str(slug)}, {sql_str(name)}, {sql_str(icon)}, {sql_int(order)})"
        for cid, slug, name, icon, order in CATEGORIES
    ]
    lines.append(",\n".join(cat_rows) + ";")
    lines.append("")

    # 4. Seed ingredients (staggered created_at cho thứ tự phân trang tất định)
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(f"-- 4. Nạp dữ liệu mẫu: ingredients ({len(ingredients_map)} nguyên liệu + 32 RF-DETR aliases)")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(
        "INSERT INTO `ingredients` (`id`, `name`, `icon`, `category_id`, `image_url`, `is_popular`, `aliases`, `created_at`) VALUES"
    )
    ing_rows = []
    total_ingredients = len(ingredients_map)
    for ing_idx, ing in enumerate(ingredients_map.values()):
        ing_ts = (base_seed_dt + timedelta(seconds=total_ingredients - ing_idx)).strftime("%Y-%m-%d %H:%M:%S")
        ing_rows.append(
            "  ("
            + ", ".join(
                [
                    sql_str(ing["id"]),
                    sql_str(ing["name"]),
                    sql_str(ing["icon"]),
                    sql_str(ing["category_id"]),
                    sql_str(ing["image_url"]),
                    sql_bool(ing["is_popular"]),
                    sql_json(ing["aliases"]),
                    sql_str(ing_ts),
                ]
            )
            + ")"
        )
    lines.append(",\n".join(ing_rows) + ";")
    lines.append("")

    # 5. Seed recipes, recipe_ingredients, recipe_steps
    recipe_rows: list[str] = []
    ri_rows: list[str] = []
    step_rows: list[str] = []
    total_recipes = len(recipes_raw)

    for r_idx, recipe in enumerate(recipes_raw, start=1):
        recipe_id = f"recipe-book-{r_idx:04d}"
        name = clean_text(recipe.get("name")) or f"Món ăn {r_idx}"
        description = clean_text(recipe.get("description")) or ""
        image_url = (recipe.get("image_url") or "").strip().replace("\\", "/")
        difficulty = (recipe.get("difficulty") or "medium").strip().lower()
        servings = int(recipe.get("servings") or 2)
        cuisine_type = clean_text(recipe.get("cuisine_type")) or "Vietnamese"
        diet_tags = [clean_text(t) for t in (recipe.get("diet_tags") or []) if clean_text(t)]
        cook_time = infer_cook_time_minutes(recipe.get("cook_time_minutes"), difficulty, diet_tags)
        source = clean_text(recipe.get("source"))
        is_featured = name in FEATURED_RECIPE_NAMES
        # Giãn cách created_at 1 giây để ORDER BY created_at DESC phân trang tất định, không trùng trang
        recipe_ts = (base_seed_dt + timedelta(seconds=total_recipes - r_idx + 1)).strftime("%Y-%m-%d %H:%M:%S")

        recipe_rows.append(
            "  ("
            + ", ".join(
                [
                    sql_str(recipe_id),
                    sql_str(name),
                    sql_str(description),
                    sql_str(image_url),
                    sql_int(cook_time),
                    sql_str(difficulty),
                    sql_int(servings),
                    sql_str(cuisine_type),
                    sql_json(diet_tags),
                    sql_str(source),
                    sql_bool(is_featured),
                    "0",
                    "0",
                    sql_str(recipe_ts),
                    sql_str(recipe_ts),
                ]
            )
            + ")"
        )

        for i_idx, ing in enumerate(recipe.get("ingredients", []), start=1):
            ing_name = clean_text(ing.get("name")) or ""
            ing_id = ingredients_map[ing_name]["id"] if ing_name in ingredients_map else None
            quantity = clean_text(str(ing.get("quantity") or "")) or ""
            unit = clean_text(ing.get("unit") or "") or ""
            is_optional = bool(ing.get("is_optional", False))
            ri_id = f"rig-book-{r_idx:04d}-{i_idx:02d}"

            ri_rows.append(
                "  ("
                + ", ".join(
                    [
                        sql_str(ri_id),
                        sql_str(recipe_id),
                        sql_str(ing_id),
                        sql_str(quantity),
                        sql_str(unit),
                        sql_bool(is_optional),
                        sql_int(i_idx),
                    ]
                )
                + ")"
            )

        for s_idx, step in enumerate(recipe.get("instructions", []), start=1):
            step_number = int(step.get("step_number") or s_idx)
            title = clean_text(step.get("title"))
            step_desc = clean_text(step.get("description")) or ""
            step_img = clean_text(step.get("image_url"))
            duration = step.get("duration_minutes")
            tip = clean_text(step.get("tip"))
            step_id = f"rst-book-{r_idx:04d}-{s_idx:02d}"

            step_rows.append(
                "  ("
                + ", ".join(
                    [
                        sql_str(step_id),
                        sql_str(recipe_id),
                        sql_int(step_number),
                        sql_str(title),
                        sql_str(step_desc),
                        sql_str(step_img),
                        sql_int(duration),
                        sql_str(tip),
                    ]
                )
                + ")"
            )

    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(f"-- 5. Nạp dữ liệu mẫu: recipes ({len(recipe_rows)} công thức)")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(
        "INSERT INTO `recipes` (`id`, `name`, `description`, `image_url`, `cook_time_minutes`, `difficulty`, `servings`, `cuisine_type`, `diet_tags`, `source`, `is_featured`, `total_favorites`, `total_views`, `created_at`, `updated_at`) VALUES"
    )
    lines.append(",\n".join(recipe_rows) + ";")
    lines.append("")

    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(f"-- 6. Nạp dữ liệu mẫu: recipe_ingredients ({len(ri_rows)} định lượng)")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(
        "INSERT INTO `recipe_ingredients` (`id`, `recipe_id`, `ingredient_id`, `quantity`, `unit`, `is_optional`, `sort_order`) VALUES"
    )
    lines.append(",\n".join(ri_rows) + ";")
    lines.append("")

    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(f"-- 7. Nạp dữ liệu mẫu: recipe_steps ({len(step_rows)} bước hướng dẫn)")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(
        "INSERT INTO `recipe_steps` (`id`, `recipe_id`, `step_number`, `title`, `description`, `image_url`, `duration_minutes`, `tip`) VALUES"
    )
    lines.append(",\n".join(step_rows) + ";")
    lines.append("")

    lines.append("COMMIT;")
    lines.append("")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append("-- 8. Cập nhật thống kê chỉ mục InnoDB cho Query Optimizer")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append(
        "ANALYZE TABLE `ingredient_categories`, `ingredients`, `recipes`, "
        "`recipe_ingredients`, `recipe_steps`, `pantry_items`, `scan_sessions`;"
    )
    lines.append("")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append("-- 9. Kiểm tra nhanh số lượng bản ghi sau khi nạp")
    lines.append("-- -----------------------------------------------------------------------------")
    lines.append("SELECT 'ingredient_categories' AS table_name, COUNT(*) AS total_rows FROM `ingredient_categories`")
    lines.append("UNION ALL SELECT 'ingredients', COUNT(*) FROM `ingredients`")
    lines.append("UNION ALL SELECT 'recipes', COUNT(*) FROM `recipes`")
    lines.append("UNION ALL SELECT 'recipe_ingredients', COUNT(*) FROM `recipe_ingredients`")
    lines.append("UNION ALL SELECT 'recipe_steps', COUNT(*) FROM `recipe_steps`")
    lines.append("UNION ALL SELECT 'pantry_items', COUNT(*) FROM `pantry_items`")
    lines.append("UNION ALL SELECT 'scan_sessions', COUNT(*) FROM `scan_sessions`;")
    lines.append("")

    OUTPUT_SQL_PATH.write_text("\n".join(lines), encoding="utf-8", newline="\n")

    print(
        f"Generated {OUTPUT_SQL_PATH.name}: "
        f"categories={len(CATEGORIES)}, ingredients={len(ingredients_map)}, "
        f"recipes={len(recipe_rows)}, recipe_ingredients={len(ri_rows)}, steps={len(step_rows)}, "
        f"verified_images={len(available_images)}, missing_images={len(missing_images)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
