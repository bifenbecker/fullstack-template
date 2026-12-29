"""Runtime environments."""

from enum import StrEnum


class Env(StrEnum):
    """Supported application environments."""

    DEV = "dev"
    TESTING = "testing"
    PROD = "prod"
