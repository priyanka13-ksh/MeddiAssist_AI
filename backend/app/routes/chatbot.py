from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import ChatMessage, ChatSession, User
from ..schemas.chat import ChatHistoryResponse, ChatRequest, ChatResponse
from ..services.chatbot_service import generate_reply

router = APIRouter(prefix="/api/chat", tags=["Chat"])


def _get_or_create_session(db: Session, profile_id: int, session_id: int | None) -> ChatSession:
    if session_id is not None:
        session = (
            db.query(ChatSession)
            .filter(ChatSession.id == session_id, ChatSession.profile_id == profile_id)
            .first()
        )
        if session is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chat session not found.")
        return session

    session = ChatSession(profile_id=profile_id)
    db.add(session)
    db.commit()
    db.refresh(session)
    return session


@router.post("", response_model=ChatResponse)
def send_message(
    payload: ChatRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, payload.profile_id)
    session = _get_or_create_session(db, profile.id, payload.session_id)

    user_message = ChatMessage(session_id=session.id, sender="user", text=payload.message)
    db.add(user_message)
    db.commit()

    reply_text = generate_reply(payload.message, language=payload.language)
    assistant_message = ChatMessage(session_id=session.id, sender="assistant", text=reply_text)
    db.add(assistant_message)
    db.commit()
    db.refresh(assistant_message)

    return ChatResponse(session_id=session.id, reply=assistant_message)


@router.get("/history", response_model=ChatHistoryResponse)
def history(
    session_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    session = (
        db.query(ChatSession)
        .join(ChatSession.profile)
        .filter(ChatSession.id == session_id, ChatSession.profile.has(user_id=user.id))
        .first()
    )
    if session is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Chat session not found.")

    messages = (
        db.query(ChatMessage).filter(ChatMessage.session_id == session.id).order_by(ChatMessage.created_at.asc()).all()
    )
    return ChatHistoryResponse(session_id=session.id, messages=messages)
