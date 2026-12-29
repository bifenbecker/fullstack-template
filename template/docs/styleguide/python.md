# Python

- Check existing code and libraries before adding a new implementation.
- Make control flow explicit and keep nesting shallow.
- Do not add code comments. Keep docstrings brief and focused on purpose.

## Typing

- Annotate every function, method and attribute.
- Use modern syntax: `Type | None`, `list[str]`, `dict[str, int]`.
- Reserve `Any` for genuinely untyped boundaries, such as a library without annotations.
- Prefer protocols and generics to abstract base classes and inheritance.

## Immutability

- Prefer immutable data structures and avoid mutable global state.
- Use a `tuple` for a collection that never changes.
- Mark constants with `Final`.

## Named values

Give meaningful strings and numbers a name. Use `StrEnum` for a fixed set of string values.

```python
from typing import Final

RETRY_LIMIT: Final[int] = 3


def can_retry(retries: int) -> bool:
    return retries < RETRY_LIMIT
```

## Nested definitions and helpers

Nest a function or class only when it needs to capture local values beyond `self` or `cls`.
Keep each helper in the module that owns its behavior.
Import a shared function directly, call a method on its owner or inject the dependency when the caller supplies it.

```python
from collections.abc import Callable


class Service:
    def __init__(self, normalize: Callable[[str], str]) -> None:
        self.normalize: Callable[[str], str] = normalize

    def label(self, value: str) -> str:
        return self.normalize(value)
```

## Conditional expressions

Use a conditional expression when the condition and both results are easy to scan.
Keep each branch together. Extract a long predicate or use an `if` statement when the condition gets lost.

```python
def answer(confirmed: bool) -> str:
    return "yes" if confirmed else "no"


def message(confirmed: bool) -> str:
    return (
        "Your change has been confirmed."
        if confirmed
        else "Please confirm your change."
    )
```

## Docstrings

Follow the [Google Python Style Guide](https://google.github.io/styleguide/pyguide.html#381-docstrings).
Summarize the purpose in one short English sentence. Leave implementation details in the code.
Omit docstrings on `__init__` and other special methods.
Use `Args`, `Returns` and `Raises` only when the signature leaves part of the contract unclear.

```python
from typing import Protocol


class Reader(Protocol):
    """Read a range of bytes."""

    async def read(self, offset: int, /) -> bytes:
        """Read from the given byte offset.

        Args:
            offset: Zero-based position in the stream.

        Returns:
            The remaining bytes, or an empty sequence at the end.

        Raises:
            ValueError: If the offset is negative.
        """
        ...
```

## Reuse

- Extend an existing implementation when it owns the behavior.
- Allow repetition until the shared rule is clear. Revisit extraction on the third occurrence.

## Naming

- Name files after their purpose. Prefer `order_entity.py` to `entities.py`.
- Use a property for state derived from existing attributes and a method for work.
- Choose concrete names that make sense without reading the type or neighboring lines.
- Prefix an instance name with its component role when that helps distinguish similar instances.

## State and transitions

Several boolean flags can describe contradictory states.
Use one enumeration for mutually exclusive states and control the transitions explicitly.
Use pattern matching or a lookup table when each state has a distinct action.

```python
from dataclasses import dataclass
from datetime import datetime
from enum import StrEnum


class OrderStatus(StrEnum):
    ACTIVE = "active"
    IN_DELIVERY = "in_delivery"
    CLOSED = "closed"


@dataclass
class Order:
    created_at: datetime
    status: OrderStatus = OrderStatus.ACTIVE

    def dispatch(self) -> None:
        if self.status is not OrderStatus.ACTIVE:
            raise ValueError("Only active orders can be dispatched")
        self.status = OrderStatus.IN_DELIVERY
```
