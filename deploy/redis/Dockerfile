FROM redis:8-alpine@sha256:5af80107c1eeecb484a2269b80a26d12bfa6521787da4663bd9f19f60a163483

RUN apk upgrade --no-cache busybox busybox-binsh ssl_client libcrypto3 libssl3

# Match the application ACL group and fail the build if the base identity changes.
RUN test "$(id -u redis)" = 999 && test "$(id -g redis)" = 1000
USER redis
