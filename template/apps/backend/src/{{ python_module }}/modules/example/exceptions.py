"""Example exceptions."""

from typing import ClassVar

from app_errors import AppError, ErrorKind


class ExampleModuleError(AppError):
    """Base error for the example module."""

    domain: ClassVar[str] = "example"


class ExampleInvalidError(ExampleModuleError):
    """The supplied example is invalid."""

    kind: ClassVar[ErrorKind] = ErrorKind.INVALID_ARGUMENT
    name: ClassVar[str] = "example_invalid"
    title: ClassVar[str] = "Example invalid"
