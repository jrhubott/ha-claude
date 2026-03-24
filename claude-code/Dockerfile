ARG BUILD_FROM
FROM ${BUILD_FROM}

# Install system dependencies
# ttyd is not in Debian bookworm repos so we download the static binary
RUN apt-get update && apt-get install -y --no-install-recommends \
        openssh-server \
        tmux \
        git \
        curl \
        nano \
        vim-tiny \
        procps \
        pwgen \
        jq \
    && rm -rf /var/lib/apt/lists/*

# Install ttyd static binary
ARG TTYD_VERSION=1.7.7
RUN ARCH="$(dpkg --print-architecture)" && \
    case "${ARCH}" in \
        amd64)   TTYD_ARCH="x86_64" ;; \
        arm64)   TTYD_ARCH="aarch64" ;; \
        *)       echo "Unsupported architecture: ${ARCH}"; exit 1 ;; \
    esac && \
    curl -fsSL \
        "https://github.com/tsl0922/ttyd/releases/download/${TTYD_VERSION}/ttyd.${TTYD_ARCH}" \
        -o /usr/local/bin/ttyd && \
    chmod +x /usr/local/bin/ttyd

# Install Claude Code via official installer
# The binary installs to ~/.local/share/claude/ with a symlink at ~/.local/bin/claude
RUN curl -fsSL https://claude.ai/install.sh | bash

# Ensure claude is available in all shells
ENV PATH="/root/.local/bin:${PATH}"

# Persist PATH for non-s6 shells (SSH, etc.)
RUN echo 'export PATH="/root/.local/bin:${PATH}"' >> /etc/profile.d/local-bin.sh

# SSH directory
RUN mkdir -p /var/run/sshd

# Copy filesystem overlay (cont-init.d, services.d, default CLAUDE.md)
COPY rootfs /
RUN chmod a+x \
        /etc/cont-init.d/01-claude.sh \
        /etc/cont-init.d/02-ssh.sh \
        /etc/services.d/ttyd/run \
        /etc/services.d/sshd/run
