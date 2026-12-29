from datetime import time

from pydantic import BaseModel, ConfigDict


class ProfileOut(BaseModel):
    """O que o app recebe. O identificador do usuário fica de fora: o app já o tem no token."""

    model_config = ConfigDict(from_attributes=True)

    timezone: str
    sleep_start: time
    sleep_end: time
    daily_limit_minutes: int
    gap_minutes: int
    block_min_minutes: int
    block_max_minutes: int
    guaranteed_block: bool
    weight_urgency: int
    weight_importance: int
    weight_goal: int
    weight_effort: int
    weight_delay: int
