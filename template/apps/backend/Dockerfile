FROM python:3.14.11-slim@sha256:6d1ef73b35eb9aa9e2e268517bc82e2e8ec7a74dbac397b46c70b020331084d0 AS base
WORKDIR /apps/backend

FROM base AS build
COPY --from=ghcr.io/astral-sh/uv:0.14.0@sha256:63f073253f2826c7776cfd6072c08003422c4ada0ed87c7edc734ad2358f2c7f /uv /usr/local/bin/uv
COPY apps/backend/pyproject.toml apps/backend/uv.lock ./
COPY packages/ /packages/
RUN --mount=type=cache,target=/root/.cache/uv \
    UV_HTTP_TIMEOUT=90 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never \
    uv sync --locked --no-default-groups --no-install-project --no-editable

FROM base AS runtime
ENV PATH="/apps/backend/.venv/bin:${PATH}" \
    PYTHONPATH=/apps/backend/src \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
COPY --from=build /apps/backend/.venv ./.venv
COPY apps/backend/alembic.ini apps/backend/main.py apps/backend/settings.toml ./
COPY apps/backend/migrations ./migrations
COPY apps/backend/src ./src
USER 10001:10001
EXPOSE 8000
CMD ["granian", "--interface", "asgi", "--log-level", "warning", "--host", "0.0.0.0", "--port", "8000", "main:app"]
