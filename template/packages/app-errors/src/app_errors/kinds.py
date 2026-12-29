"""The canonical kinds of failure.

The vocabulary is `google.rpc.Code` — the same sixteen names gRPC and Google APIs use. It is
taken as given rather than invented so that a new kind never has to be argued about, and it is
domain-independent: a module says what kind of failure it had, not what HTTP status it wants.
"""

from enum import StrEnum


class ErrorKind(StrEnum):
    """What kind of failure occurred, independent of how it will be reported."""

    CANCELLED = "cancelled"
    UNKNOWN = "unknown"
    INVALID_ARGUMENT = "invalid_argument"
    DEADLINE_EXCEEDED = "deadline_exceeded"
    NOT_FOUND = "not_found"
    ALREADY_EXISTS = "already_exists"
    PERMISSION_DENIED = "permission_denied"
    RESOURCE_EXHAUSTED = "resource_exhausted"
    FAILED_PRECONDITION = "failed_precondition"
    ABORTED = "aborted"
    OUT_OF_RANGE = "out_of_range"
    UNIMPLEMENTED = "unimplemented"
    INTERNAL = "internal"
    UNAVAILABLE = "unavailable"
    DATA_LOSS = "data_loss"
    UNAUTHENTICATED = "unauthenticated"
