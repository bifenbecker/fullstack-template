"""The base application error."""

from dataclasses import dataclass, field, fields
from functools import partial
from typing import Any, ClassVar, Self

from app_errors.kinds import ErrorKind


@dataclass(kw_only=True, eq=False)
class AppError(Exception):
    """A failure worth reporting to the caller.

    Every class attribute has a default, so an error can never be raised half-declared and make
    the code that renders it fail instead of rendering it.

    Attributes:
        detail: What went wrong this time, for a developer reading a log or a response.
        context: The values that make the detail actionable — ids, names, limits.
        errors: Nested errors, when this one aggregates several.
        kind: What kind of failure this is. The boundary derives the response status from it.
        domain: The area that owns this error — a module name, or `app` for the shared ones.
        name: The identity of this error type within its domain, in snake_case.
        title: A short, stable summary of the error type. It does not vary between occurrences.
    """

    detail: str
    context: dict[str, object] = field(default_factory=dict)
    errors: tuple["AppError", ...] = ()

    kind: ClassVar[ErrorKind] = ErrorKind.INTERNAL
    domain: ClassVar[str] = "app"
    name: ClassVar[str] = "unknown"
    title: ClassVar[str] = "Application error"

    def __post_init__(self) -> None:
        # Exception.__new__ keeps every constructor argument in `args`, which is what logs and
        # tracebacks read. Without this they show the whole argument tuple, or nothing at all.
        Exception.__init__(self, self.detail)
        # The caller keeps its own dict; enriching this error must not write through to it.
        self.context = dict(self.context)

    def __reduce__(self) -> tuple[Any, ...]:
        # Exception's own __reduce__ calls the constructor positionally, which a kw_only
        # dataclass rejects, leaving the error unpicklable and impossible to deep-copy. Only
        # fields the constructor accepts can be passed back to it; the rest travel as state.
        arguments = {field.name: getattr(self, field.name) for field in fields(self) if field.init}
        return partial(type(self), **arguments), (), self.__dict__

    @property
    def code(self) -> str:
        """The stable machine-readable identity of this error type, as `domain.name`."""
        return f"{self.domain}.{self.name}"

    def with_context(self, **values: object) -> Self:
        """Add context known further up the stack and return the same error.

        Part of what makes an error actionable is known by the caller rather than by the code
        that raised it. Enriching in place keeps the type and the cause chain intact instead of
        wrapping the error in a new one.

        Args:
            **values: Extra context entries.

        Returns:
            This same error.
        """
        self.context.update(values)
        return self
