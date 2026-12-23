"""Tiện ích phát hiện thiết bị PyTorch (CUDA/MPS/CPU) và hỗ trợ nạp checkpoint an toàn trên nhiều môi trường phần cứng.

Shared PyTorch weight-loading utility (single source of truth for PyTorch 2.6+)."""

from __future__ import annotations


def configure_trusted_torch() -> None:
    """Ensure trusted local checkpoints load cleanly under PyTorch 2.6+ default weights_only."""
    import torch

    if getattr(torch.load, "_food_ai_patched", False):
        return

    orig_load = torch.load

    def _patched_load(*args, **kwargs):
        kwargs.setdefault("weights_only", False)
        return orig_load(*args, **kwargs)

    _patched_load._food_ai_patched = True  # type: ignore[attr-defined]
    torch.load = _patched_load  # type: ignore[assignment]
