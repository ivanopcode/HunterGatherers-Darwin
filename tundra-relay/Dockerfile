# Multi-stage build for the Tundra Clans relay server.
# Build context is the repo root: the server package (./server) depends on the sibling RelayProtocol
# package (repo root), so the whole tree must be present.

# ---- build ----
FROM swift:6.0-jammy AS build
WORKDIR /src
COPY . .
WORKDIR /src/server
RUN swift build -c release --product tundra-relay-server && \
    cp "$(swift build -c release --show-bin-path)/tundra-relay-server" /tundra-relay-server

# ---- runtime ----
FROM swift:6.0-jammy-slim AS runtime
WORKDIR /app
COPY --from=build /tundra-relay-server /app/tundra-relay-server
ENV PORT=8080
EXPOSE 8080
ENTRYPOINT ["/app/tundra-relay-server"]
