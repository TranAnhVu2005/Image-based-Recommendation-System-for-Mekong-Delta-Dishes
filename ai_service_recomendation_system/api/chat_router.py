"""
Router API cho Trợ lý nấu ăn RAG (Opop), bao gồm cả luồng streaming SSE.
Các endpoint:
- POST   /api/ai/chat/sessions
- GET    /api/ai/chat/sessions
- GET    /api/ai/chat/sessions/{session_id}/messages
- DELETE /api/ai/chat/sessions/{session_id}
- POST   /api/ai/chat/sessions/{session_id}/messages
- POST   /api/ai/chat/sessions/{session_id}/messages/stream
"""

from __future__ import annotations

import json
import logging
from typing import Optional

from fastapi import APIRouter, HTTPException, Request
from fastapi.responses import JSONResponse, StreamingResponse

from rag import ChatService, get_chat_service
from .schemas import CreateChatSessionRequest, SendChatMessageRequest

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/api/ai/chat", tags=["Chat"])


def _get_chat_service(request: Request) -> ChatService:
    """Lấy instance ChatService gắn sẵn trên app.state, nếu chưa có thì khởi tạo mới."""
    service = getattr(request.app.state, "chat_service", None)
    if service is None:
        service = get_chat_service()
        request.app.state.chat_service = service
    return service


@router.post("/sessions")
async def create_chat_session(
    request: Request,
    payload: Optional[CreateChatSessionRequest] = None,
):
    chat_service = _get_chat_service(request)
    title = payload.title if payload else None
    session_id = payload.id if payload else None
    session = chat_service.create_session(title=title, session_id=session_id)
    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "data": session,
            "message": "Tạo chat session thành công",
        },
    )


@router.get("/sessions")
async def list_chat_sessions(request: Request):
    chat_service = _get_chat_service(request)
    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "data": chat_service.list_sessions(),
            "message": "Lấy danh sách phiên chat thành công",
        },
    )


@router.get("/sessions/{session_id}/messages")
async def get_chat_messages(session_id: str, request: Request):
    chat_service = _get_chat_service(request)
    messages = chat_service.get_messages(session_id)
    if messages is None:
        raise HTTPException(status_code=404, detail=f"Chat session '{session_id}' not found")
    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "data": messages,
            "message": "Lấy lịch sử tin nhắn thành công",
        },
    )


@router.delete("/sessions/{session_id}")
async def delete_chat_session(session_id: str, request: Request):
    chat_service = _get_chat_service(request)
    if not chat_service.delete_session(session_id):
        raise HTTPException(status_code=404, detail=f"Chat session '{session_id}' not found")
    return JSONResponse(
        status_code=200,
        content={
            "success": True,
            "data": {"deleted": True},
            "message": "Đã xóa phiên chat",
        },
    )


@router.post("/sessions/{session_id}/messages")
async def send_chat_message(
    session_id: str,
    payload: SendChatMessageRequest,
    request: Request,
):
    if not payload.message or not payload.message.strip():
        raise HTTPException(status_code=400, detail="message không được để trống")

    chat_service = _get_chat_service(request)
    try:
        result = chat_service.chat(
            session_id=session_id,
            message=payload.message.strip(),
            recipes=payload.recipes,
            user_pantry=payload.user_pantry,
            user_context=payload.user_context,
        )
        return JSONResponse(
            status_code=200,
            content={
                "success": True,
                "data": result,
                "message": "Gửi tin nhắn thành công",
            },
        )
    except Exception as exc:
        logger.error("[Chat API] Error handling chat message: %s", exc, exc_info=True)
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/sessions/{session_id}/messages/stream")
async def stream_chat_message(
    session_id: str,
    payload: SendChatMessageRequest,
    request: Request,
):
    """Server-Sent Events (SSE) chat token stream."""
    if not payload.message or not payload.message.strip():
        raise HTTPException(status_code=400, detail="message không được để trống")

    chat_service = _get_chat_service(request)

    def event_stream():
        try:
            for chunk in chat_service.stream_chat(
                session_id=session_id,
                message=payload.message.strip(),
                recipes=payload.recipes,
                user_pantry=payload.user_pantry,
                user_context=payload.user_context,
            ):
                if chunk:
                    yield f"data: {json.dumps({'chunk': chunk}, ensure_ascii=False)}\n\n"
            yield "data: [DONE]\n\n"
        except Exception as exc:
            yield f"data: {json.dumps({'error': str(exc)}, ensure_ascii=False)}\n\n"

    return StreamingResponse(
        event_stream(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )
