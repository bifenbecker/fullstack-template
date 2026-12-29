"""Application errors: one base type, a canonical set of kinds, and how they are reported.

Everything here is standard library only. Wiring the errors into a web framework is the
application's job, not this package's.
"""

from app_errors.app_error import AppError
from app_errors.internal_error import InternalError
from app_errors.kinds import ErrorKind
from app_errors.problem_details import PROBLEM_MEDIA_TYPE, ProblemDetails, to_problem_details
from app_errors.too_many_attempts_error import TooManyAttemptsError
from app_errors.validation_failed_error import ValidationFailedError

__all__ = [
    "PROBLEM_MEDIA_TYPE",
    "AppError",
    "ErrorKind",
    "InternalError",
    "ProblemDetails",
    "TooManyAttemptsError",
    "ValidationFailedError",
    "to_problem_details",
]
