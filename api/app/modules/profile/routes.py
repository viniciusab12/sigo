from fastapi import APIRouter

from app.core.database import UserSession
from app.core.security import CurrentUser
from app.modules.profile import service
from app.modules.profile.schemas import ProfileOut

router = APIRouter(prefix="/v1/profile", tags=["profile"])


@router.get("")
def read_profile(session: UserSession, user_id: CurrentUser) -> ProfileOut:
    """Perfil de quem está conectado."""
    return ProfileOut.model_validate(service.get_or_create(session, user_id))
