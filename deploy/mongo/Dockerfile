FROM golang:1.27.5-bookworm AS go

FROM mongo:7.0.50 AS builder
# Match the MongoDB runtime's libc and Kerberos libraries for CGO builds.
# Use Ubuntu repositories for OS patches; the MongoDB release is pinned in FROM.
RUN apt-get -o Dir::Etc::sourceparts=- update && \
    apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
    gcc libc6-dev libkrb5-dev pkg-config && rm -rf /var/lib/apt/lists/*
COPY --from=go /usr/local/go /usr/local/go
ENV PATH=/usr/local/go/bin:$PATH
WORKDIR /build
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/root/go/pkg/mod go mod download
RUN --mount=type=cache,target=/root/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    mkdir -p /out/tools && \
    for tool in bsondump mongodump mongoexport mongofiles mongoimport mongorestore mongostat mongotop; do \
      CGO_ENABLED=1 go build -mod=readonly -trimpath -buildmode=pie -tags=gssapi,failpoints \
        -ldflags='-s -w -X main.VersionStr=100.20.1 -X main.GitCommit=99fd6bc7140e31e0287a9b4ef7e03194d834c7f0' \
        -o "/out/tools/$tool" "github.com/mongodb/mongo-tools/$tool/main" || exit 1; \
    done && \
    CGO_ENABLED=0 go build -mod=readonly -trimpath -ldflags='-s -w' -o /out/gosu github.com/tianon/gosu

FROM alpine:3.25 AS yaml
ADD --checksum=sha256:7f005cf0b8ee639b4557e0e321dc067c1f2aa0a442d096e03f2ab53353738794 https://registry.npmjs.org/js-yaml/-/js-yaml-3.15.2.tgz /tmp/js-yaml.tgz
RUN mkdir -p /out && tar -xzf /tmp/js-yaml.tgz -C /out --strip-components=1 \
    package/package.json package/dist/js-yaml.js

FROM mongo:7.0.50
RUN apt-get -o Dir::Etc::sourceparts=- update && \
    apt-get -o Dir::Etc::sourceparts=- upgrade -y && rm -rf /var/lib/apt/lists/*
COPY --from=builder /out/tools/ /usr/bin/
COPY --from=builder /out/gosu /usr/local/bin/gosu
COPY --from=yaml /out/ /opt/js-yaml/
