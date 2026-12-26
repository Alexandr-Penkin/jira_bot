FROM golang:1.27.5-alpine3.25 AS builder

RUN apk upgrade --no-cache && apk add --no-cache ca-certificates

WORKDIR /app

COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY . .

# CMD_PATH selects which binary this image contains. Default keeps the
# existing monolith build at ./cmd/bot. Phase 1 adds ./cmd/webhook-svc
# and future phases will add more.
ARG CMD_PATH=./cmd/bot

RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/go/pkg/mod \
    CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /app/service ${CMD_PATH}

FROM alpine:3.25

RUN apk upgrade --no-cache && apk add --no-cache ca-certificates tzdata

COPY --from=builder /app/service /service

EXPOSE 8080

ENTRYPOINT ["/service"]
