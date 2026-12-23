"""Script tiện ích khởi chạy nhanh hoặc kiểm tra endpoint AI Service đã deploy trên Modal."""

#!/usr/bin/env python
"""
Modal Serverless CLI Launcher for Food AI Service (TSV2026-122).
Usage:
    python serve_modal.py          # Interactive dev server (stops on Ctrl+C)
    python serve_modal.py --test   # Cloud GPU smoke test
"""

from __future__ import annotations

import os
import subprocess
import sys

if sys.stdout and hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
if sys.stderr and hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")

from dotenv import load_dotenv

load_dotenv()


def print_header() -> None:
    detector = os.getenv("INGREDIENT_MODEL", "rfdetr")
    llm = os.getenv("LLM_PROVIDER", "none")
    gpu = os.getenv("MODAL_GPU", "T4")
    print("\n" + "=" * 65)
    print("        [FOOD AI SERVICE — TSV2026-122] MODAL RUNNER")
    print("=" * 65)
    print(f"[*] Detector    : {detector.upper()}")
    print(f"[*] LLM Provider: {llm.upper()}")
    print(f"[*] Modal GPU   : Nvidia {gpu}")
    print("=" * 65)


def main() -> None:
    print_header()
    try:
        import modal  # noqa: F401
    except ImportError:
        print("\n[!] Chưa cài đặt thư viện 'modal'. Chạy: pip install modal")
        sys.exit(1)

    is_test_mode = any(flag in sys.argv for flag in ("--test", "--run", "run"))
    cmd = [
        sys.executable,
        "-m",
        "modal",
        "run" if is_test_mode else "serve",
        "modal_app.py",
    ]

    try:
        env = os.environ.copy()
        env["PYTHONUTF8"] = "1"
        env["PYTHONIOENCODING"] = "utf-8"
        subprocess.run(cmd, check=True, env=env)
    except KeyboardInterrupt:
        print("\n[OK] Đã dừng Modal server an toàn.")
    except subprocess.CalledProcessError as exc:
        print(f"\n[!] Modal thoát với mã lỗi {exc.returncode}. Kiểm tra `modal setup`.")
        sys.exit(exc.returncode)


if __name__ == "__main__":
    main()
