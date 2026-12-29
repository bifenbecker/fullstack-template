"""The error a rate-limited attempt is answered with."""

from dataclasses import dataclass
from math import ceil
from typing import TYPE_CHECKING, ClassVar, Self

from app_errors.app_error import AppError
from app_errors.kinds import ErrorKind

if TYPE_CHECKING:
    from datetime import timedelta


@dataclass(kw_only=True, eq=False)
class TooManyAttemptsError(AppError):
    """Too many failed attempts; the caller may retry after the wait in its context.

    Never carries how many attempts are left — only the time until the next one is allowed.
    """

    kind: ClassVar[ErrorKind] = ErrorKind.RESOURCE_EXHAUSTED
    domain: ClassVar[str] = "app"
    name: ClassVar[str] = "too_many_attempts"
    title: ClassVar[str] = "Too many attempts"

    @classmethod
    def after(cls, retry_after: timedelta) -> Self:
        """Build the error, carrying how long to wait before retrying.

        Args:
            retry_after: The time until the next attempt is allowed.

        Returns:
            The error, with `retry_after_seconds` in its context.
        """
        seconds = max(0, ceil(retry_after.total_seconds()))
        return cls(
            detail="Too many attempts; wait before retrying.",
            context={"retry_after_seconds": seconds},
        )
