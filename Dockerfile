FROM golang:1.27.5-alpine3.25 AS builder

RUN apk upgrade --no-cache && apk add --no-cache ca-certificates

WORKDIR /app

COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod,sharing=locked \
    go mod download

COPY . .

# Compile the fleet once. Limit compiler concurrency on small servers and
# share the same build result across all service images.
ARG GO_BUILD_PARALLELISM=1
RUN --mount=type=cache,target=/root/.cache/go-build,sharing=locked \
    --mount=type=cache,target=/go/pkg/mod,sharing=locked \
    CGO_ENABLED=0 GOOS=linux GOMAXPROCS=${GO_BUILD_PARALLELISM} \
    go build -p "${GO_BUILD_PARALLELISM}" -trimpath -ldflags="-s -w" -o /out/ ./cmd/...

FROM alpine:3.25

RUN apk upgrade --no-cache && apk add --no-cache ca-certificates tzdata

# Select a single binary from the common build without copying the whole fleet.
ARG CMD_PATH=./cmd/bot
RUN --mount=type=bind,from=builder,source=/out,target=/out \
    cp "/out/${CMD_PATH##*/}" /service

EXPOSE 8080

ENTRYPOINT ["/service"]
