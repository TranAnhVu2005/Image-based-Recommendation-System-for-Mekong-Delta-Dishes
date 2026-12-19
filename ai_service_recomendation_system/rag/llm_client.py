"""
Client gọi LLM hợp nhất cho cả gợi ý công thức RAG và Trợ lý nấu ăn Opop.
Dùng `httpx` thuần (không phụ thuộc cứng SDK `openai`) để giao tiếp với các endpoint
tương thích OpenAI (Gemini, OpenAI, HuggingFace, Ollama), Qwen 2.5 cục bộ/Modal,
và chế độ RAG nội bộ offline khi không cấu hình LLM.
"""

from __future__ import annotations

import json
import logging
import re
from typing import Any, Dict, Iterator, List, Optional

import httpx

from core.config import LLMSettings, build_llm_settings

logger = logging.getLogger(__name__)


class LLMUnavailableError(RuntimeError):
    """Raised when no LLM provider is configured or the upstream LLM call fails."""


def flatten_messages_for_qwen(messages: List[Dict[str, str]]) -> str:
    """Gộp lịch sử hội thoại thành một chuỗi prompt duy nhất để gửi lên endpoint /chat trên Modal."""
    blocks: List[str] = []
    for msg in messages:
        role = (msg.get("role") or "user").strip().lower()
        content = (msg.get("content") or "").strip()
        if not content:
            continue
        if role == "system":
            blocks.append(f"### Hướng dẫn hệ thống\n{content}")
        elif role == "user":
            blocks.append(f"### Người dùng\n{content}")
        elif role == "assistant":
            blocks.append(f"### Trợ lý\n{content}")
        else:
            blocks.append(content)
    return "\n\n".join(blocks)


class LLMClient:
    """Multi-provider, fault-tolerant LLM client with JSON parsing and SSE streaming."""

    def __init__(self, settings: Optional[LLMSettings] = None):
        self.settings: LLMSettings = settings or build_llm_settings()
        logger.info(
            "Initialized LLMClient (provider=%s, model=%s, configured=%s)",
            self.settings.provider,
            self.settings.model,
            self.settings.is_configured,
        )

    @property
    def provider(self) -> str:
        return self.settings.provider

    @property
    def model(self) -> str:
        return self.settings.model

    @property
    def is_configured(self) -> bool:
        return self.settings.is_configured

    def public_summary(self) -> Dict[str, Any]:
        return self.settings.public_summary()

    def _build_headers(self) -> Dict[str, str]:
        headers = {"Content-Type": "application/json"}
        if self.settings.api_key:
            headers["Authorization"] = f"Bearer {self.settings.api_key}"
        return headers

    def _chat_endpoint(self) -> str:
        base = (self.settings.base_url or "https://api.openai.com/v1/").rstrip("/")
        return f"{base}/chat/completions"

    def chat_completions(
        self,
        messages: List[Dict[str, str]],
        *,
        temperature: float = 0.3,
        max_tokens: int = 2048,
        response_format: Optional[Dict[str, str]] = None,
    ) -> str:
        """Execute a chat completion and return assistant text content."""
        if not self.is_configured:
            raise LLMUnavailableError(
                f"LLM provider '{self.provider}' is not configured (missing API key or disabled)."
            )

        if self.provider == "qwen":
            return self._qwen_generate(messages, temperature=temperature, max_tokens=max_tokens)

        effective_max_tokens = max(256, max_tokens) if self.provider == "gemini" else max_tokens
        payload: Dict[str, Any] = {
            "model": self.model,
            "messages": messages,
            "temperature": temperature,
            "max_tokens": effective_max_tokens,
        }
        if response_format:
            payload["response_format"] = response_format

        url = self._chat_endpoint()
        headers = self._build_headers()
        timeout = httpx.Timeout(self.settings.request_timeout_seconds, connect=10.0)

        try:
            with httpx.Client(timeout=timeout) as client:
                resp = client.post(url, headers=headers, json=payload)
                if resp.status_code == 400 and response_format:
                    payload.pop("response_format", None)
                    resp = client.post(url, headers=headers, json=payload)
                resp.raise_for_status()
                data = resp.json()
        except Exception as exc:
            raise LLMUnavailableError(f"LLM request failed ({self.provider}): {exc}") from exc

        choices = data.get("choices") or []
        if not choices:
            raise LLMUnavailableError(f"Empty choices returned by {self.provider}")
        message = choices[0].get("message") or {}
        content = (message.get("content") or "").strip()
        if not content:
            raise LLMUnavailableError(f"Empty text content returned by {self.provider}")
        return content

    def chat_completions_stream(
        self,
        messages: List[Dict[str, str]],
        *,
        temperature: float = 0.5,
        max_tokens: int = 2048,
    ) -> Iterator[str]:
        """Yield incremental text chunks from the configured LLM provider."""
        if not self.is_configured:
            raise LLMUnavailableError(
                f"LLM provider '{self.provider}' is not configured."
            )

        if self.provider == "qwen":
            if self.settings.qwen_api_url:
                yield self._qwen_generate(messages, temperature=temperature, max_tokens=max_tokens)
                return
            from .qwen_service import get_qwen_service

            qwen = get_qwen_service()
            yield from qwen.generate_stream(
                messages, max_new_tokens=max_tokens, temperature=temperature
            )
            return

        effective_max_tokens = max(256, max_tokens) if self.provider == "gemini" else max_tokens
        payload: Dict[str, Any] = {
            "model": self.model,
            "messages": messages,
            "temperature": temperature,
            "max_tokens": effective_max_tokens,
            "stream": True,
        }
        url = self._chat_endpoint()
        headers = self._build_headers()
        timeout = httpx.Timeout(self.settings.request_timeout_seconds, connect=10.0)

        try:
            with httpx.Client(timeout=timeout) as client:
                with client.stream("POST", url, headers=headers, json=payload) as resp:
                    resp.raise_for_status()
                    for raw_line in resp.iter_lines():
                        if not raw_line:
                            continue
                        line = raw_line.strip()
                        if not line.startswith("data:"):
                            continue
                        data_str = line[len("data:"):].strip()
                        if data_str == "[DONE]":
                            break
                        try:
                            chunk_obj = json.loads(data_str)
                        except json.JSONDecodeError:
                            continue
                        choices = chunk_obj.get("choices") or []
                        if not choices:
                            continue
                        delta = choices[0].get("delta") or {}
                        text_piece = delta.get("content")
                        if text_piece:
                            yield text_piece
        except Exception as exc:
            raise LLMUnavailableError(f"LLM stream failed ({self.provider}): {exc}") from exc

    def _qwen_generate(
        self,
        messages: List[Dict[str, str]],
        *,
        temperature: float,
        max_tokens: int,
    ) -> str:
        if self.settings.qwen_api_url:
            payload = {
                "message": flatten_messages_for_qwen(messages),
                "max_new_tokens": max_tokens,
                "temperature": temperature,
            }
            timeout = httpx.Timeout(self.settings.request_timeout_seconds, connect=10.0)
            try:
                with httpx.Client(timeout=timeout) as client:
                    resp = client.post(self.settings.qwen_api_url, json=payload)
                    resp.raise_for_status()
                    data = resp.json()
            except Exception as exc:
                raise LLMUnavailableError(f"Remote Qwen HTTP call failed: {exc}") from exc
            if data.get("error"):
                raise LLMUnavailableError(str(data["error"]))
            reply = (data.get("reply") or data.get("content") or "").strip()
            if not reply:
                raise LLMUnavailableError("Remote Qwen returned empty reply.")
            return reply

        from .qwen_service import get_qwen_service

        try:
            return get_qwen_service().generate(
                messages, max_new_tokens=max_tokens, temperature=temperature
            )
        except Exception as exc:
            raise LLMUnavailableError(f"Local Qwen generation failed: {exc}") from exc

    def generate(
        self,
        prompt: str,
        system_prompt: Optional[str] = None,
        temperature: float = 0.2,
        max_tokens: int = 2048,
        response_format: Optional[Dict[str, str]] = None,
    ) -> str:
        messages: List[Dict[str, str]] = []
        if system_prompt:
            messages.append({"role": "system", "content": system_prompt})
        messages.append({"role": "user", "content": prompt})
        return self.chat_completions(
            messages,
            temperature=temperature,
            max_tokens=max_tokens,
            response_format=response_format,
        )

    def generate_json(
        self,
        prompt: str,
        system_prompt: Optional[str] = None,
        temperature: float = 0.2,
    ) -> Dict[str, Any]:
        resp_fmt = {"type": "json_object"} if self.provider in ("gemini", "openai") else None
        raw_text = self.generate(
            prompt,
            system_prompt=system_prompt,
            temperature=temperature,
            max_tokens=2048,
            response_format=resp_fmt,
        )
        return self._extract_json(raw_text)

    @staticmethod
    def _extract_json(text: str) -> Dict[str, Any]:
        clean = (text or "").strip()
        if not clean:
            return {}

        try:
            parsed = json.loads(clean)
            if isinstance(parsed, dict):
                return parsed
        except Exception:
            pass

        fence_match = re.search(r"```(?:json)?\s*([\s\S]*?)(?:```|$)", clean)
        if fence_match and fence_match.group(1).strip():
            candidate = fence_match.group(1).strip()
            try:
                parsed = json.loads(candidate)
                if isinstance(parsed, dict):
                    return parsed
            except Exception:
                clean = candidate

        start = clean.find("{")
        end = clean.rfind("}")
        if start != -1 and end != -1 and end > start:
            try:
                parsed = json.loads(clean[start : end + 1])
                if isinstance(parsed, dict):
                    return parsed
            except Exception:
                pass

        if start != -1:
            snippet = re.sub(r"```.*$", "", clean[start:]).rstrip()
            snippet = re.sub(r",\s*$", "", snippet)
            for closure in ("}", "\n]}", "\n}\n}", '"\n]}'):
                try:
                    parsed = json.loads(snippet + closure)
                    if isinstance(parsed, dict):
                        return parsed
                except Exception:
                    continue

        logger.warning("Failed to parse JSON from LLM output: %s", text[:200])
        return {}


_llm_client: Optional[LLMClient] = None


def get_llm_client() -> LLMClient:
    """Singleton getter for the unified LLMClient."""
    global _llm_client
    if _llm_client is None:
        _llm_client = LLMClient()
    return _llm_client


def reset_llm_client() -> None:
    """Reset cached singleton (useful in tests when overriding env vars)."""
    global _llm_client
    _llm_client = None
