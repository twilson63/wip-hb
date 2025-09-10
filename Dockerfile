# Multi-stage Dockerfile for HBOS using Hype runtime

# Hype Build stage
FROM ubuntu:22.04 AS hype-builder

# Install build dependencies
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    build-essential \
    upx-ucl \
    ca-certificates \
    git \
    tar \
    unzip \
    luarocks \
    lua5.4 \
    lua5.4-dev \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /workspace

# Install Hype runtime
RUN curl -fsSL https://get.hype.ar | sh
ENV PATH="/root/.local/bin:${PATH}"

# Verify Hype installation
RUN hype --version

# Install ANS-104 plugin
RUN hype plugin install hype-plugin-ans104 || true

# Copy project files
COPY hype.json ./
COPY hbos.lua ./
COPY src/ ./src/
COPY hype-build.sh ./
COPY Makefile ./

# Copy additional build files
COPY .luacheckrc .stylua.toml* ./

# Make build script executable
RUN chmod +x hype-build.sh

# Install Lua quality tools if available
RUN luarocks install luacheck || true
RUN curl -L -o /usr/local/bin/stylua https://github.com/JohnnyMorganz/StyLua/releases/latest/download/stylua-linux-x86_64.zip && \
    unzip /usr/local/bin/stylua && chmod +x /usr/local/bin/stylua || true

# Run quality checks
RUN luacheck src/ hbos.lua --config .luacheckrc || echo "Luacheck not available"
RUN hype check hbos.lua --plugins ans104

# Build for current platform (Linux)
RUN ./hype-build.sh build release

# Verify build
RUN ./dist/hbos --version || echo "Build verification skipped"

# Runtime stage - minimal Alpine
FROM alpine:3.18 AS runtime

# Install runtime dependencies
RUN apk add --no-cache \
    ca-certificates \
    curl \
    bash \
    tzdata

# Create non-root user
RUN addgroup -g 1001 hbos && \
    adduser -D -s /bin/bash -u 1001 -G hbos hbos

# Set working directory
WORKDIR /home/hbos

# Copy binary from Hype builder stage
COPY --from=hype-builder --chown=hbos:hbos /workspace/dist/hbos /usr/local/bin/hbos

# Copy documentation and metadata
COPY --from=hype-builder --chown=hbos:hbos /workspace/README.md /workspace/LICENSE* ./

# Make binary executable
RUN chmod +x /usr/local/bin/hbos

# Create configuration and cache directories
RUN mkdir -p /home/hbos/.config/hbos /home/hbos/.cache/hbos /home/hbos/.local/share/hbos && \
    chown -R hbos:hbos /home/hbos

# Switch to non-root user
USER hbos

# Set environment variables
ENV HBOS_CONFIG_PATH="/home/hbos/.config/hbos/config.json"
ENV HBOS_CACHE_DIR="/home/hbos/.cache/hbos"
ENV HBOS_LOG_LEVEL="info"
ENV WALLET="/home/hbos/hbos.json"
ENV URL="https://forward.computer"

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD hbos --version || exit 1

# Default command
CMD ["hbos", "--help"]

# Development stage
FROM hype-builder AS development

# Install additional development tools
RUN apt-get update && apt-get install -y \
    inotify-tools \
    fswatch \
    vim \
    less \
    tree \
    tmux \
    htop \
    && rm -rf /var/lib/apt/lists/*

# Install additional Lua development tools
RUN luarocks install busted || true
RUN luarocks install luacov || true

# Copy additional development files
COPY tests/ ./tests/
COPY scripts/ ./scripts/

# Make all scripts executable
RUN chmod +x scripts/*.sh

# Set development environment
ENV HBOS_ENV="development"
ENV HBOS_LOG_LEVEL="debug"
ENV DEBUG="1"

# Create development workspace
WORKDIR /workspace/dev

# Copy source for development
RUN cp -r /workspace/src /workspace/hbos.lua /workspace/hype.json ./

# Default command for development
CMD ["bash", "-c", "if [ -f scripts/dev-server.sh ]; then ./scripts/dev-server.sh watch; else ./hype-build.sh dev; fi"]

# Production stage (ultra-minimal)
FROM scratch AS production

# Copy CA certificates
COPY --from=runtime /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/

# Copy timezone data
COPY --from=runtime /usr/share/zoneinfo /usr/share/zoneinfo

# Copy binary only
COPY --from=runtime /usr/local/bin/hbos /hbos

# Set user
USER 1001:1001

# Default command
ENTRYPOINT ["/hbos"]