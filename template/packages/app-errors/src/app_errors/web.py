"""Turning a failure into an HTTP response, without naming a web framework.

What a framework has to supply is narrow: the exceptions it raises and the way it registers a
handler. This module determines the status and response body.

Nothing here may fail: a handler that raises replaces a useful response with an empty 500.
"""

from http import HTTPStatus
from typing import TYPE_CHECKING
from urllib.parse import quote

from app_errors.internal_error import InternalError
from app_errors.problem_details import UNDISCLOSED_DETAIL, ProblemDetails, to_problem_details
from app_errors.validation_failed_error import ValidationFailedError

if TYPE_CHECKING:
    from collections.abc import Sequence


def http_problem(status: int, detail: str, *, instance: str, type_base: str) -> ProblemDetails:
    """Report a failure the framework itself raised — an unrouted path, a method not allowed.

    Args:
        status: The status the framework chose.
        detail: What it said about the failure.
        instance: What the failure happened to, usually the request path.
        type_base: Prefix the code is appended to, forming the `type` URI.

    Returns:
        The problem details.
    """
    code = f"app.http_{status}"
    try:
        title = HTTPStatus(status).phrase
    except ValueError:
        # Nothing stops a proxy convention or a gateway from using a status the standard does not
        # register, and failing to name it must not turn a deliberate answer into a 500.
        title = "Error"
    return {
        "type": f"{type_base}{code}",
        "title": title,
        "status": status,
        "detail": detail,
        "code": code,
        "instance": instance,
    }


def unexpected_problem(*, instance: str, type_base: str) -> ProblemDetails:
    """Report a failure nobody modelled.

    The response hides internal details from the caller.

    Args:
        instance: What the failure happened to, usually the request path.
        type_base: Prefix the code is appended to, forming the `type` URI.

    Returns:
        The problem details.
    """
    return to_problem_details(InternalError(detail=UNDISCLOSED_DETAIL), instance=instance, type_base=type_base)


def validation_problem(fields: Sequence[ValidationFailedError], *, instance: str, type_base: str) -> ProblemDetails:
    """Report a request that was not accepted, one entry per rejected field.

    Args:
        fields: The individual failures, built by `body_field_error` or `parameter_error`.
        instance: What the failure happened to, usually the request path.
        type_base: Prefix the code is appended to, forming the `type` URI.

    Returns:
        The problem details.
    """
    error = ValidationFailedError(detail="The request did not pass validation.", errors=tuple(fields))
    return to_problem_details(error, instance=instance, type_base=type_base)


def body_field_error(detail: str, *, path: Sequence[object], error_type: str) -> ValidationFailedError:
    """Describe one rejected field of the request body.

    Args:
        detail: What is wrong with it.
        path: Where it is in the body, outermost first.
        error_type: What the validator called the failure.

    Returns:
        The individual failure, addressed by a JSON Pointer.
    """
    return ValidationFailedError(detail=detail, context={"type": error_type, "pointer": json_pointer(path)})


def parameter_error(detail: str, *, location: str, parameter: str, error_type: str) -> ValidationFailedError:
    """Describe one rejected parameter outside the body.

    A JSON Pointer addresses the body, so a query parameter, a path segment or a header is named
    rather than pointed at.

    Args:
        detail: What is wrong with it.
        location: Where it was expected — `query`, `path`, `header`, `cookie`.
        parameter: Its name.
        error_type: What the validator called the failure.

    Returns:
        The individual failure.
    """
    return ValidationFailedError(
        detail=detail,
        context={"type": error_type, "location": location, "parameter": parameter},
    )


def json_pointer(path: Sequence[object]) -> str:
    """Address a part of the request body as a JSON Pointer (RFC 6901).

    Args:
        path: The parts of the path, outermost first.

    Returns:
        The pointer. Empty when the path is, which addresses the document as a whole.
    """
    if not path:
        return "#"
    # Two escapes, not one: `~` and `/` are what RFC 6901 reserves, and the result then has to
    # survive being a URI fragment, where a space or a percent sign is not allowed as it stands.
    escaped = (str(part).replace("~", "~0").replace("/", "~1") for part in path)
    return "#" + quote("/" + "/".join(escaped), safe="/")
