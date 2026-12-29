"""Problem details, as RFC 9457 defines them: the shape an error takes on its way out.

This is where a failure acquires an HTTP status. Nothing below the boundary knows one: an error
declares its `kind`, and the table here is the only place that turns a kind into a status, so
there is no per-error registry to forget to update.

The objects are TypedDicts rather than models of any particular library — they are plain
mappings, and whichever serializer the application uses can encode them.
"""

import json
from datetime import date, datetime, time
from decimal import Decimal
from enum import Enum
from http import HTTPStatus
from pathlib import Path
from typing import TYPE_CHECKING, Any, Final, NotRequired, TypedDict
from uuid import UUID

from app_errors.kinds import ErrorKind

if TYPE_CHECKING:
    from collections.abc import Mapping

    from app_errors.app_error import AppError

PROBLEM_MEDIA_TYPE: Final[str] = "application/problem+json"

# A relative reference is legal but NOT RECOMMENDED by RFC 9457: it ties the identity of a problem
# type to the host that served it. A deployment should pass an absolute base.
DEFAULT_TYPE_BASE: Final[str] = "/problems/"

# What a 5xx says instead of what actually happened. A failure of the service is not the caller's
# to act on, and what it was carrying — a connection string, a query, a token the driver echoed —
# is not the caller's to see.
UNDISCLOSED_DETAIL: Final[str] = "The request could not be completed."

# The google.rpc.Code mapping, with one deliberate departure: INVALID_ARGUMENT and OUT_OF_RANGE
# answer 422 rather than 400, so input this service rejects and input the framework rejects come
# back under the same status.
KIND_TO_STATUS: Final[dict[ErrorKind, HTTPStatus]] = {
    ErrorKind.INVALID_ARGUMENT: HTTPStatus.UNPROCESSABLE_CONTENT,
    ErrorKind.OUT_OF_RANGE: HTTPStatus.UNPROCESSABLE_CONTENT,
    ErrorKind.FAILED_PRECONDITION: HTTPStatus.BAD_REQUEST,
    ErrorKind.UNAUTHENTICATED: HTTPStatus.UNAUTHORIZED,
    ErrorKind.PERMISSION_DENIED: HTTPStatus.FORBIDDEN,
    ErrorKind.NOT_FOUND: HTTPStatus.NOT_FOUND,
    ErrorKind.ALREADY_EXISTS: HTTPStatus.CONFLICT,
    ErrorKind.ABORTED: HTTPStatus.CONFLICT,
    ErrorKind.RESOURCE_EXHAUSTED: HTTPStatus.TOO_MANY_REQUESTS,
    ErrorKind.CANCELLED: HTTPStatus.INTERNAL_SERVER_ERROR,
    ErrorKind.UNKNOWN: HTTPStatus.INTERNAL_SERVER_ERROR,
    ErrorKind.INTERNAL: HTTPStatus.INTERNAL_SERVER_ERROR,
    ErrorKind.DATA_LOSS: HTTPStatus.INTERNAL_SERVER_ERROR,
    ErrorKind.UNIMPLEMENTED: HTTPStatus.NOT_IMPLEMENTED,
    ErrorKind.UNAVAILABLE: HTTPStatus.SERVICE_UNAVAILABLE,
    ErrorKind.DEADLINE_EXCEEDED: HTTPStatus.GATEWAY_TIMEOUT,
}

if set(KIND_TO_STATUS) != set(ErrorKind):
    _unmapped = ", ".join(sorted(kind.value for kind in ErrorKind if kind not in KIND_TO_STATUS))
    _message = f"KIND_TO_STATUS does not cover every ErrorKind: {_unmapped}"
    raise RuntimeError(_message)


class ProblemItem(TypedDict):
    """One of the individual failures behind an aggregate error.

    A request whose body has three bad fields is one problem with three items. RFC 9457 reports
    that through an `errors` array, where each entry describes a single failure — not a problem of
    its own. `status`, `type` and `title` are deliberately absent: they describe the response, and
    there is exactly one response.

    Attributes:
        code: The machine-readable identity of this individual failure.
        detail: What is wrong with this particular thing.
        pointer: A JSON Pointer (RFC 6901) at the offending part of the request, such as `#/age`.
        context: The values behind this item — a limit that was exceeded, a value that was given.
    """

    code: str
    detail: str
    pointer: NotRequired[str]
    context: NotRequired[dict[str, Any]]


class ProblemDetails(TypedDict):
    """An error as RFC 9457 describes it.

    Attributes:
        type: URI reference identifying the problem type.
        title: A short summary of that type, the same for every occurrence.
        status: The HTTP status of this response.
        detail: What went wrong this time.
        code: Extension member: the machine-readable identity of the problem type.
        instance: URI reference identifying this particular occurrence.
        context: Extension member: the values that make the detail actionable.
        errors: Extension member: the individual failures, when this problem aggregates several.
    """

    type: str
    title: str
    status: int
    detail: str
    code: str
    instance: NotRequired[str]
    context: NotRequired[dict[str, Any]]
    errors: NotRequired[list[ProblemItem]]


def status_for(kind: ErrorKind) -> HTTPStatus:
    """Give the HTTP status that reports this kind of failure.

    Args:
        kind: The kind the error declared.

    Returns:
        The status code.
    """
    return KIND_TO_STATUS[kind]


def to_problem_details(
    error: AppError,
    *,
    instance: str | None = None,
    type_base: str = DEFAULT_TYPE_BASE,
) -> ProblemDetails:
    """Render an error as problem details.

    Args:
        error: The error to report.
        instance: What the failure happened to — usually the request path.
        type_base: Prefix the error's code is appended to, forming the `type` URI.

    Returns:
        The problem details object. When the failure is the service's own, everything specific to
        the occasion is withheld — see `UNDISCLOSED_DETAIL`.
    """
    status = status_for(error.kind)
    disclosed = status < HTTPStatus.INTERNAL_SERVER_ERROR
    problem: ProblemDetails = {
        "type": f"{type_base}{error.code}",
        "title": error.title,
        "status": int(status),
        "detail": error.detail if disclosed else UNDISCLOSED_DETAIL,
        "code": error.code,
    }
    if instance is not None:
        problem["instance"] = instance
    if not disclosed:
        return problem
    if error.context:
        problem["context"] = _json_safe(error.context)
    if error.errors:
        problem["errors"] = [_to_item(nested) for nested in error.errors]
    return problem


def _to_item(error: AppError) -> ProblemItem:
    """Reduce a nested error to one entry of the `errors` array."""
    context = _json_safe(error.context) if error.context else {}
    pointer = context.pop("pointer", None)

    item: ProblemItem = {"code": error.code, "detail": error.detail}
    if isinstance(pointer, str):
        item["pointer"] = pointer
    if context:
        item["context"] = context
    return item


def _safe_repr(value: object) -> str:
    """Represent a value even when its own `__repr__` refuses to.

    Typing cannot help here: every object has a `__repr__`, and no annotation can promise that it
    returns rather than raises.
    """
    try:
        return repr(value)
    except Exception:  # noqa: BLE001 - a hostile __repr__ must not reach the client
        return f"<unrepresentable {type(value).__name__}>"


def _encode(value: object) -> str:
    """Represent a value json cannot encode by itself."""
    match value:
        case datetime() | date() | time():
            return value.isoformat()
        case Decimal() | UUID() | Path():
            return str(value)
        case Enum():
            return str(value.value)
        case _:
            return _safe_repr(value)


def _json_safe(context: Mapping[Any, object]) -> dict[str, Any]:
    """Reduce context to values that are certainly serializable.

    Rendering an error must not be able to fail: a handler that raises replaces a useful response
    with an empty 500. Each value is reduced on its own, so one that cannot be represented does
    not drag the rest down with it. `allow_nan=False` matters — json writes bare `NaN` and
    `Infinity`, which no other parser accepts, and that surfaces only once the framework
    serializes the response.
    """
    return {key if isinstance(key, str) else _safe_repr(key): _json_safe_value(value) for key, value in context.items()}


def _json_safe_value(value: object) -> Any:  # noqa: ANN401 - whatever json accepts comes back
    """Reduce one value to something json certainly accepts."""
    try:
        return json.loads(json.dumps(value, default=_encode, allow_nan=False))
    except Exception:  # noqa: BLE001 - the last line before an empty 500
        return _safe_repr(value)
