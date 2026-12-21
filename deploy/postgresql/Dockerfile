# syntax=docker/dockerfile:1.14@sha256:4c68376a702446fc3c79af22de146a148bc3367e73c25a5803d453b6b3f722fb

FROM postgres:17@sha256:97fb53376be3e4fb1a8a61421daa69dcc3bf2fa39bda3259f5245f9a455af1a9

# Enforce authenticated APT repositories and TLS verification.
RUN printf '%s\n' \
    'APT::Update::Error-Mode "any";' \
    'APT::Get::AllowUnauthenticated "false";' \
    'Acquire::AllowInsecureRepositories "false";' \
    'Acquire::AllowDowngradeToInsecureRepositories "false";' \
    'Acquire::Check-Valid-Until "true";' \
    'Acquire::https::Verify-Peer "true";' \
    'Acquire::https::Verify-Host "true";' \
    > /etc/apt/apt.conf.d/99-labmanager-security

# Bootstrap CA certificates using authenticated Debian metadata.
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
        --no-install-recommends \
        ca-certificates=20250419+deb13u1 && \
    test -s /etc/ssl/certs/ca-certificates.crt && \
    sed -i 's|http://|https://|g' \
        /etc/apt/sources.list.d/debian.sources \
        /etc/apt/sources.list.d/pgdg.list && \
    rm -rf /var/lib/apt/lists/* && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
        --no-install-recommends --only-upgrade \
        libc-bin libc6 libssl3t64 openssl openssl-provider-legacy \
        libzstd1=1.5.7+dfsg-1+deb13u1 \
        zstd=1.5.7+dfsg-1+deb13u1 \
        login.defs=1:4.17.5-0+deb13u1 \
        passwd=1:4.17.5-0+deb13u1 && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# A prepared PGDATA volume must already be writable by postgres.
# The root-only privilege switch is unnecessary for this runtime.
RUN rm -f /usr/local/bin/gosu && ! command -v gosu
USER postgres
