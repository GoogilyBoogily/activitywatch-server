# Builds a headless aw-server-rust + aw-sync image for use as a central
# ActivityWatch aggregator on Unraid. The web UI (aw-webui) is a git submodule
# that must be built with Node and embedded into the aw-server binary at compile
# time via rust-embed — a build that skips it produces a server with no UI.
#
# Pinned bases (rust 1.96 stable, debian bookworm on both stages) keep the glibc
# versions aligned between build and runtime.

FROM rust:1.96-slim-bookworm AS build

# build-essential/pkg-config for the Rust build; nodejs to build the web UI.
RUN apt-get update && apt-get install -y --no-install-recommends \
        git build-essential pkg-config curl ca-certificates \
    && curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

# CI passes the resolved upstream commit SHA so the layer cache only busts when
# upstream actually changes.
ARG AW_REF=master

# --recurse-submodules pulls aw-webui; without it the UI is missing.
RUN git clone --recurse-submodules https://github.com/ActivityWatch/aw-server-rust /src
WORKDIR /src
RUN git checkout "${AW_REF}" && git submodule update --init --recursive

# Build the web UI first, then compile the server with the built assets embedded.
# The binaries are aw-server (NOT aw-server-rust) and aw-sync.
RUN cd aw-webui && npm ci && npm run build
RUN AW_WEBUI_DIR=/src/aw-webui/dist cargo build --release --bin aw-server --bin aw-sync

FROM debian:bookworm-slim
# ca-certificates is required at runtime: aw-sync makes HTTPS calls and has no
# trust store otherwise.
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/target/release/aw-server /usr/local/bin/
COPY --from=build /src/target/release/aw-sync   /usr/local/bin/
EXPOSE 5600

# Default to the server bound to all interfaces so Caddy and the sync container
# can reach it. The sync container overrides this command.
CMD ["aw-server", "--host", "0.0.0.0"]
