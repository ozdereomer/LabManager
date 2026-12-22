# syntax=docker/dockerfile:1.14@sha256:4c68376a702446fc3c79af22de146a148bc3367e73c25a5803d453b6b3f722fb

# The production default remains Debian. Alpine is a CI comparison only.
ARG API_RUNTIME=debian
FROM python:3.12.16-slim-trixie@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016 AS debian

# Apply targeted Debian security updates
RUN apt-get -o APT::Update::Error-Mode=any update && \
    apt-get install -y --no-install-recommends --only-upgrade \
        libc-bin libc6 libssl3t64 openssl openssl-provider-legacy \
        libzstd1 \
        login.defs \
        passwd && \
    rm -rf /var/lib/apt/lists/*

# Create a dedicated non-root runtime identity
RUN groupadd --system --gid 999 app && \
    useradd --system --uid 999 --gid app \
        --home-dir /app --no-create-home \
        --shell /usr/sbin/nologin app

FROM python:3.12.16-alpine3.24@sha256:c5ba3deef00c7758561a0f03c26f44f10589263d40e732b8748e0d1f38f6dd89 AS alpine
RUN apk upgrade --no-cache && \
    addgroup -S -g 10001 app && \
    adduser -S -D -H -u 10001 -G app -h /app -s /sbin/nologin app

FROM ${API_RUNTIME} AS base
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# Install hash-verified build tooling
COPY --chown=0:0 --chmod=644 requirements-build.lock .

RUN python -m pip install \
    --require-hashes \
    --only-binary=:all: \
    --force-reinstall \
    -r requirements-build.lock

# Install hash-verified production dependencies
COPY --chown=0:0 --chmod=644 requirements.lock .

RUN python -m pip install \
    --require-hashes \
    --only-binary=:all: \
    -r requirements.lock && \
    python -m pip check

# Application source must not be owned by the runtime user
COPY --chown=0:0 --chmod=u=rwX,go=rX app/ ./app/
COPY --chown=0:0 --chmod=u=rwX,go=rX migrations/ ./migrations/
COPY --chown=0:0 --chmod=644 alembic.ini .

FROM base AS test

COPY --chown=0:0 --chmod=644 requirements-dev.lock .

RUN python -m pip install \
    --require-hashes \
    --only-binary=:all: \
    -r requirements-dev.lock && \
    python -m pip check

COPY --chown=0:0 --chmod=u=rwX,go=rX tests/ ./tests/
COPY --chown=0:0 --chmod=644 pytest.ini .

ENV COVERAGE_FILE=/tmp/.coverage

USER app

CMD ["python", "-m", "pytest", "-q", "-p", "no:cacheprovider"]

FROM base AS production

# The runtime only needs the verified dependencies, not pip's vendored tools.
RUN python -m pip uninstall --yes pip && \
    python -c "from importlib.util import find_spec; assert find_spec('pip') is None"

USER app

EXPOSE 8000

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log", "--log-config", "/app/app/uvicorn_log_config.json"]
