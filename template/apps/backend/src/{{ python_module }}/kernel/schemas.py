"""The base schemas every endpoint's request and response bodies are built from."""

from pydantic import BaseModel, ConfigDict
from pydantic.alias_generators import to_camel


class Schema(BaseModel):
    """The conventions the HTTP boundary applies to every body it reads or writes."""

    model_config = ConfigDict(extra="forbid", alias_generator=to_camel, populate_by_name=True)


class SchemaRequest(Schema):
    """A body the API accepts."""


class SchemaResponse(Schema):
    """A body the API returns."""

    model_config = ConfigDict(from_attributes=True)
