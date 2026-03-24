#!/usr/bin/with-contenv bashio

bashio::log.info "Setting up Claude Code environment..."

# --- API Key ---
API_KEY="$(bashio::config 'anthropic_api_key')"
if bashio::config.has_value 'anthropic_api_key'; then
    # Available to interactive login shells (bash -l sources /etc/profile.d/)
    echo "export ANTHROPIC_API_KEY='${API_KEY}'" > /etc/profile.d/claude-env.sh
    # Available to s6-managed services via with-contenv
    mkdir -p /var/run/s6/container_environment
    printf '%s' "${API_KEY}" > /var/run/s6/container_environment/ANTHROPIC_API_KEY
    bashio::log.info "Anthropic API key configured."
else
    bashio::log.warning "No Anthropic API key set. Claude Code will prompt for authentication."
fi

# --- Persistence: ~/.claude ---
# Symlink ~/.claude to /addon_configs/self so settings and memories survive rebuilds.
# /addon_configs/self is the Supervisor-provided path for this add-on's own config dir.
PERSIST_DIR="/addon_configs/self/claude"
mkdir -p "${PERSIST_DIR}"

if [ -d /root/.claude ] && [ ! -L /root/.claude ]; then
    # Migrate any existing data
    cp -a /root/.claude/. "${PERSIST_DIR}/" 2>/dev/null || true
    rm -rf /root/.claude
fi
ln -sf "${PERSIST_DIR}" /root/.claude

# --- Default CLAUDE.md ---
# Copy the default context file on first run so users can customize it later.
if [ ! -f /root/.claude/CLAUDE.md ]; then
    bashio::log.info "Installing default CLAUDE.md for Claude Code context..."
    cp /etc/claude/CLAUDE.md /root/.claude/CLAUDE.md
fi

# --- Convenience symlinks in home directory ---
for dir in homeassistant addon_configs addons backup media share ssl; do
    target="/${dir}"
    link="/root/${dir}"
    if [ -d "${target}" ] && [ ! -e "${link}" ]; then
        ln -sf "${target}" "${link}"
    fi
done

# --- Default working directory ---
# Set to /homeassistant so running `claude` starts in the HA config dir.
if ! grep -q 'cd /homeassistant' /root/.bashrc 2>/dev/null; then
    cat >> /root/.bashrc << 'EOF'

# Start in HA config directory
if [ -d /homeassistant ] && [ "$(pwd)" = "/root" ]; then
    cd /homeassistant
fi
EOF
fi

bashio::log.info "Claude Code environment ready."
