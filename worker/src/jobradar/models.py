"""The validated shape every source adapter must produce."""

from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class Listing(BaseModel):
    model_config = ConfigDict(str_max_length=20000, allow_inf_nan=False, extra="forbid")
    title: str = Field(min_length=2, max_length=220)
    company: str = Field(min_length=1, max_length=180)
    description: str | None = None
    location: str | None = Field(default=None, max_length=500)
    apply_url: str
    external_id: str = Field(max_length=2048, min_length=1)
    posted_at: datetime | None = None
    expires_at: datetime | None = None
    salary_min: float | None = Field(None, ge=0)
    salary_max: float | None = Field(None, ge=0)
    salary_currency: str | None = Field(None, max_length=10)
    salary_period: str | None = None
    work_mode: str | None = None
    employment_type: str | None = None
    experience_level: str | None = None
