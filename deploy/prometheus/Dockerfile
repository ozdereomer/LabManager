FROM node@sha256:4eabf740921417159781f2fe98764be94c594417065395601227f186da727cf9 AS frontend

WORKDIR /source

RUN chown node:node /source

USER node

ENV HOME=/home/node
ENV npm_config_prefix=/home/node/.npm-global
ENV PATH=/home/node/.npm-global/bin:$PATH
ENV CI=true

RUN npm install --global --no-audit --no-fund pnpm@11.29.0 \
    && test "$(pnpm --version)" = "11.29.0"

RUN git clone --depth 1 --branch v3.16.0 \
    https://github.com/prometheus/prometheus.git . \
    && test "$(git rev-parse HEAD)" = \
    "e2e28adeee2c5883d000fc82aca6008cfbf7e96d"

COPY --chown=node:node frontend-dependencies.patch frontend-development.patch /tmp/

RUN echo "34998640bd74a7db7f1d9f148120164df26b54038a82072a100beda717580d1b  /tmp/frontend-dependencies.patch" | sha256sum -c - \
    && echo "6a69041a679f72889c878a6e0814bbca945e4f6e416eaa61f95f6329d4aa374c  /tmp/frontend-development.patch" | sha256sum -c - \
    && git apply --check /tmp/frontend-dependencies.patch \
    && git apply /tmp/frontend-dependencies.patch \
    && git apply --check /tmp/frontend-development.patch \
    && git apply /tmp/frontend-development.patch

RUN make assets

RUN scripts/compress_assets.sh \
    && test -s web/ui/embed.go \
    && grep -Fq 'var EmbedFS embed.FS' web/ui/embed.go

FROM golang@sha256:e65b9442d27a8cbb2fde9128832d75154664528d8ab6b5b6e951800d613cc12a AS builder

WORKDIR /source

ENV GOTOOLCHAIN=local
ENV GOFLAGS=-mod=readonly
ENV CGO_ENABLED=0

COPY --from=frontend --chown=0:0 /source /source

RUN test "$(git rev-parse HEAD)" = "e2e28adeee2c5883d000fc82aca6008cfbf7e96d"
COPY dependencies.patch /tmp/dependencies.patch

RUN test "$(go env GOVERSION)" = "go1.27.4" \
    && echo "484c4290ee889949ade3bc37b941ca2fa9d36f21e71f5729078a8e77869137e0  /tmp/dependencies.patch" | sha256sum -c - \
    && git apply --check /tmp/dependencies.patch \
    && git apply /tmp/dependencies.patch

RUN go mod download \
    && go mod verify \
    && test "$(go list -m -f '{{.Version}}' golang.org/x/net)" = "v0.62.0" \
    && test "$(go list -m -f '{{.Version}}' golang.org/x/crypto)" = "v0.58.1-0.20261009181718-2f1f834330b2"

RUN set -eu; \
    test "$(go env GOHOSTOS)" = "linux"; \
    test "$(go env GOHOSTARCH)" = "amd64"; \
    test "$(go env GOPATH)" = "/go"; \
    tmp="$(mktemp -d)"; \
    trap 'rm -rf "$tmp"' EXIT; \
    curl --fail --silent --show-error --location \
        --retry 3 --proto '=https' \
        https://github.com/prometheus/promu/releases/download/v0.20.0/promu-0.20.0.linux-amd64.tar.gz \
        -o "$tmp/promu.tar.gz"; \
    echo "24472f844d97a40e1ad8346f95e7abc5d9fd582148819287c252911a2f752971  $tmp/promu.tar.gz" | sha256sum -c -; \
    tar -xOzf "$tmp/promu.tar.gz" \
        promu-0.20.0.linux-amd64/promu > "$tmp/promu"; \
    echo "02dbc9d02f5ae24ac489b17cb0a226d3bbca915c5a330297c329c397aea298b8  $tmp/promu" | sha256sum -c -; \
    install -D -m 0755 "$tmp/promu" /go/bin/promu

RUN echo "02dbc9d02f5ae24ac489b17cb0a226d3bbca915c5a330297c329c397aea298b8  /go/bin/promu" | sha256sum -c - \
    && make common-build \
    && echo "02dbc9d02f5ae24ac489b17cb0a226d3bbca915c5a330297c329c397aea298b8  /go/bin/promu" | sha256sum -c - \
    && test -x /source/prometheus \
    && test -x /source/promtool

FROM prom/prometheus@sha256:e04987641b57704f408e31f6373ba4138ecf27cb4a165d24aabb6c38fddd0f06

COPY --from=builder --chown=65534:65534 --chmod=0755 /source/prometheus /bin/prometheus
COPY --from=builder --chown=65534:65534 --chmod=0755 /source/promtool /bin/promtool

USER 65534:65534
