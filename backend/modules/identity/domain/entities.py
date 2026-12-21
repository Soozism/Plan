"""
Identity domain entities.
"""
from __future__ import annotations
from dataclasses import dataclass
from datetime import datetime
import uuid
from shared.domain.entities import AggregateRoot
from shared.domain.value_objects import Email


@dataclass
class User(AggregateRoot):
    """User aggregate root."""
    email: Email
    password_hash: str
    first_name: str = ""
    last_name: str = ""
    is_active: bool = True
    is_verified: bool = False
    last_login: datetime | None = None
    date_joined: datetime = None

    def __post_init__(self):
        if self.date_joined is None:
            self.date_joined = datetime.now()

    @property
    def full_name(self) -> str:
        return f"{self.first_name} {self.last_name}".strip()

    def verify_email(self) -> None:
        self.is_verified = True
        self.increment_version()

    def deactivate(self) -> None:
        self.is_active = False
        self.increment_version()

    def activate(self) -> None:
        self.is_active = True
        self.increment_version()

    def update_last_login(self) -> None:
        self.last_login = datetime.now()
        self.increment_version()
