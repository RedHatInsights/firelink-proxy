# Build stage - compile Caddy from source
FROM registry.access.redhat.com/hi/go:1.27.5-builder@sha256:7e1ee5de46eec7615da55ea1725edb8b617c756b967d372dfb31db96df55233b AS build

WORKDIR /workspace

# Download and build Caddy
# Using a specific version for reproducibility
ARG CADDY_VERSION=v2.9.1

RUN git clone --branch ${CADDY_VERSION} --depth 1 https://github.com/caddyserver/caddy.git && \
    cd caddy/cmd/caddy && \
    go build -trimpath -ldflags="-s -w" -o /workspace/caddy-binary

# Runtime stage - distroless, non-root
FROM registry.access.redhat.com/hi/go:1.27.5@sha256:8baf89b47f9941f4e88ea3bd5bebfe99aa1e07445f097bc3600436b0210d280f

WORKDIR /opt/app-root/src

# Copy Caddy binary from build stage
COPY --from=build --chown=65532:0 /workspace/caddy-binary /usr/local/bin/caddy

# Copy Caddyfile configuration
COPY --chown=65532:0 ./Caddyfile /etc/caddy/Caddyfile

# Set XDG directories to locations Caddy can write to
# Caddy needs these for locks, storage, and config autosave
ENV XDG_DATA_HOME=/tmp/caddy/data \
    XDG_CONFIG_HOME=/tmp/caddy/config

# Expose port 8000 (HTTP, no TLS)
EXPOSE 8000

# Run as non-root user (default in HI images is 65532)
USER 65532

ENTRYPOINT ["/usr/local/bin/caddy", "run", "--config", "/etc/caddy/Caddyfile"]
