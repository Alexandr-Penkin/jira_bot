FROM golang:1.27.5-alpine3.25 AS builder
WORKDIR /build
# Lock the Caddy release and its patched dependencies separately from the bot.
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -mod=readonly -trimpath -ldflags='-s -w -X github.com/caddyserver/caddy/v2.CustomVersion=v2.11.9' \
      -o /out/caddy github.com/caddyserver/caddy/v2/cmd/caddy

FROM caddy:2.11.9
RUN apk upgrade --no-cache
COPY --from=builder /out/caddy /usr/bin/caddy
RUN setcap cap_net_bind_service=p /usr/bin/caddy
