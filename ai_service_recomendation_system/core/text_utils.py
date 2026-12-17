"""Shared Vietnamese text normalization and ingredient formatting utilities."""

from __future__ import annotations

import unicodedata
from typing import Any, Dict, Optional


def remove_accents(text: str) -> str:
    """Normalize Vietnamese text by removing diacritics, handling đ/Đ, lowercasing."""
    if not text:
        return ""
    cleaned = text.replace("đ", "d").replace("Đ", "D")
    nfd = unicodedata.normalize("NFD", cleaned)
    stripped = "".join(ch for ch in nfd if unicodedata.category(ch) != "Mn")
    return unicodedata.normalize("NFC", stripped).lower().strip()


def format_ingredient_amount(quantity: Optional[str], unit: Optional[str]) -> str:
    """Format ingredient quantity + unit cleanly for display or prompts."""
    q = (quantity or "").strip()
    u = (unit or "").strip()
    if q and u:
        return f"{q} {u}"
    return q or u or ""


def ingredient_label(ing: Dict[str, Any]) -> str:
    """Render an ingredient dict as 'Name (amount)'."""
    name = str(ing.get("name") or "").strip()
    if not name:
        return ""
    if ing.get("amount"):
        amount = str(ing["amount"]).strip()
        return f"{name} ({amount})" if amount else name
    amount = format_ingredient_amount(ing.get("quantity"), ing.get("unit"))
    return f"{name} ({amount})" if amount else name
