"""Shared pytest configuration and deterministic test fixtures for Food AI Service."""

from __future__ import annotations

import os
import sys
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
if str(ROOT_DIR) not in sys.path:
    sys.path.insert(0, str(ROOT_DIR))

# Deterministic offline defaults for test runs
os.environ.setdefault("INGREDIENT_MODEL", "yolo26")
os.environ.setdefault("LLM_PROVIDER", "none")
os.environ.setdefault("DATABASE_URL", "")
os.environ.setdefault("AI_API_KEY", "")
