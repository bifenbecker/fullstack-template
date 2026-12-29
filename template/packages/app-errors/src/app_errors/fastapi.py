"""The FastAPI adapter: what this framework raises, and how a handler is registered on it.

Everything the answer itself is made of lives in `web`; this module only translates. Swapping the
framework means writing a sibling of this file, not touching anything else.
"""

from http import HTTPStatus
from typing import TYPE_CHECKING, Any, Final, cast

from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException
from starlette.responses import Response

from app_errors.app_error import AppError
from app_errors.problem_details import (
    DEFAULT_TYPE_BASE,
    PROBLEM_MEDIA_TYPE,
    ProblemDetails,
    to_problem_details,
)
from app_errors.web import (
    body_field_error,
    http_problem,
    parameter_error,
    unexpected_problem,
    validation_problem,
)

if TYPE_CHECKING:
    from collections.abc import Awaitable, Callable, Mapping

    from fastapi import FastAPI, Request
    from starlette.requests import HTTPConnection
    from starlette.types import ExceptionHandler

    from app_errors.validation_failed_error import ValidationFailedError

type ResponseSpec = dict[int | str, dict[str, Any]]
# Each handler declares the exception it is registered for, so the guard that wraps them cannot
# name one signature they all satisfy.
type Handler = Callable[[Any, Any], Awaitable[Response]]

PROBLEM_SCHEMA_REF: Final[dict[str, str]] = {"$ref": "#/components/schemas/ProblemDetails"}

# A response with one of these carries no body, and a server rejects or truncates one that does.
_BODYLESS_STATUSES: Final[frozenset[int]] = frozenset({HTTPStatus.NO_CONTENT, HTTPStatus.NOT_MODIFIED})


def problem_responses(*statuses: HTTPStatus) -> ResponseSpec:
    """Describe the given statuses as problem details, for the API description to publish.

    Args:
        *statuses: The statuses an endpoint can answer with.

    Returns:
        A mapping to pass as `responses`, on one route or on the application. Combine several
        with `|`.
    """
    return {int(status): {"model": ProblemDetails, "description": status.phrase} for status in statuses}


# Any endpoint can answer with these, so the application declares them once for all of them.
DEFAULT_ERROR_RESPONSES: Final[ResponseSpec] = problem_responses(
    HTTPStatus.UNPROCESSABLE_CONTENT,
    HTTPStatus.INTERNAL_SERVER_ERROR,
)


def install_problem_details(app: FastAPI, *, type_base: str = DEFAULT_TYPE_BASE) -> FastAPI:
    """Make this application report every failure as RFC 9457 problem details.

    Both on the wire and in its own description. Every subclass of AppError is covered, and its
    status follows from the kind it declares, so a new error type needs no registration here.

    Args:
        app: The application to install the handlers on.
        type_base: Prefix an error's code is appended to, forming the `type` URI. A deployment
            should pass an absolute base: a relative one ties the identity of a problem type to
            the host that served it.

    Returns:
        The same application.
    """
    handlers = _Handlers(type_base)
    for exception, handler in (
        (AppError, handlers.app_error),
        (RequestValidationError, handlers.request_validation),
        (StarletteHTTPException, handlers.http_exception),
        (Exception, handlers.unexpected),
    ):
        # Starlette types a handler as taking a bare Exception, while it dispatches by class and
        # hands each one the exception it registered for.
        app.add_exception_handler(exception, cast("ExceptionHandler", _http_only(handler)))
    # Declared here rather than asked of the caller: the handlers and the description they are
    # described by are one decision, and leaving half of it optional makes the two disagree.
    app.router.responses = {**DEFAULT_ERROR_RESPONSES, **app.router.responses}
    describe = app.openapi

    def openapi() -> dict[str, Any]:
        return _publish_problem_media_type(describe())

    app.openapi = openapi
    return app


class _Handlers:
    """The four handlers, over one prefix for the `type` URI."""

    def __init__(self, type_base: str) -> None:
        self._type_base = type_base

    async def app_error(self, request: Request, exc: AppError) -> Response:
        """Answer an error this application raised."""
        return self._respond(to_problem_details(exc, **self._where(request)))

    async def request_validation(self, request: Request, exc: RequestValidationError) -> Response:
        """Answer a request the framework would not accept."""
        fields = [_to_field_error(raw) for raw in exc.errors()]
        return self._respond(validation_problem(fields, **self._where(request)))

    async def http_exception(self, request: Request, exc: StarletteHTTPException) -> Response:
        """Answer a failure the framework itself raised."""
        problem = http_problem(exc.status_code, str(exc.detail), **self._where(request))
        # A challenge on a 401 and the allowed methods on a 405 are what make those answers
        # usable; the framework put them on the exception, and dropping them breaks the contract.
        return self._respond(problem, headers=exc.headers)

    async def unexpected(self, request: Request, exc: Exception) -> Response:
        """Answer whatever is left."""
        # User middleware runs above the handlers registered here, so an AppError raised in it
        # arrives as an unexpected exception. It is still an AppError and still knows its status.
        if isinstance(exc, AppError):
            return await self.app_error(request, exc)
        return self._respond(unexpected_problem(**self._where(request)))

    def _where(self, request: Request) -> dict[str, str]:
        """Give what every problem is built with."""
        return {"instance": request.url.path, "type_base": self._type_base}

    @staticmethod
    def _respond(problem: ProblemDetails, *, headers: Mapping[str, str] | None = None) -> Response:
        """Turn the problem into an HTTP response."""
        status = problem["status"]
        given = dict(headers) if headers else None
        if status in _BODYLESS_STATUSES:
            return Response(status_code=status, headers=given)
        return JSONResponse(status_code=status, content=problem, media_type=PROBLEM_MEDIA_TYPE, headers=given)


def _http_only(handler: Handler) -> Handler:
    """Let a handler see only what it was written for.

    Starlette dispatches a failure in a WebSocket through the same table, handing the handler a
    connection that has no method and no response to send. Re-raising leaves the framework to close
    the socket, which is the only sensible answer there.
    """

    async def guarded(connection: HTTPConnection, exc: Exception) -> Response:
        if connection.scope["type"] != "http":
            raise exc
        return await handler(connection, exc)

    return guarded


def _to_field_error(raw_error: Mapping[str, object]) -> ValidationFailedError:
    """Translate one entry of what pydantic reports about a rejected request."""
    raw_location = raw_error.get("loc")
    location = tuple(raw_location) if isinstance(raw_location, tuple | list) else ()
    detail = str(raw_error.get("msg", ""))
    error_type = str(raw_error.get("type", "unknown"))
    if location[:1] == ("body",):
        # A body that is not JSON at all is reported at a byte offset, and a pointer into the
        # document it failed to become would misrepresent that as an index.
        path = () if error_type == "json_invalid" else location[1:]
        return body_field_error(detail, path=path, error_type=error_type)
    if location:
        # Everything after the place it was expected in is the name, so a parameter nested in a
        # query model keeps the path that identifies it.
        name = ".".join(str(part) for part in location[1:]) or str(location[0])
        return parameter_error(detail, location=str(location[0]), parameter=name, error_type=error_type)
    return body_field_error(detail, path=(), error_type=error_type)


def _publish_problem_media_type(document: dict[str, Any]) -> dict[str, Any]:
    """Publish the RFC 9457 media type in the OpenAPI document."""
    operations = (operation for path in document.get("paths", {}).values() for operation in path.values())
    for operation in operations:
        if not isinstance(operation, dict):
            continue
        for response in operation.get("responses", {}).values():
            _update_problem_content(response.get("content", {}))
    return document


def _update_problem_content(content: dict[str, Any]) -> None:
    for media_type, media in tuple(content.items()):
        if media_type != PROBLEM_MEDIA_TYPE and media.get("schema") == PROBLEM_SCHEMA_REF:
            content[PROBLEM_MEDIA_TYPE] = content.pop(media_type)
