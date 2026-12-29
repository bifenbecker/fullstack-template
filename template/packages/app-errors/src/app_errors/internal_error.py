"""The error raised in place of a failure nobody modelled."""

from dataclasses import dataclass
from typing import ClassVar

from app_errors.app_error import AppError
from app_errors.kinds import ErrorKind


@dataclass(kw_only=True, eq=False)
class InternalError(AppError):
    """The fallback for an exception that is not an AppError."""

    kind: ClassVar[ErrorKind] = ErrorKind.INTERNAL
    domain: ClassVar[str] = "app"
    name: ClassVar[str] = "internal"
    title: ClassVar[str] = "Internal error"
