"""The error that carries a request's individual validation problems."""

from dataclasses import dataclass
from typing import ClassVar

from app_errors.app_error import AppError
from app_errors.kinds import ErrorKind


@dataclass(kw_only=True, eq=False)
class ValidationFailedError(AppError):
    """The request was not accepted; each individual problem is in `errors`."""

    kind: ClassVar[ErrorKind] = ErrorKind.INVALID_ARGUMENT
    domain: ClassVar[str] = "app"
    name: ClassVar[str] = "validation_failed"
    title: ClassVar[str] = "Validation failed"
