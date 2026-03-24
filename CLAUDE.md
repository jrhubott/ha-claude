# Home Assistant Claude Code Add-on Repository

## Project Purpose

This repository is a Home Assistant add-on repository that provides the **Claude Code** add-on — a Docker-based app that runs Anthropic's Claude Code CLI inside Home Assistant. It gives Claude Code direct access to the HA filesystem so you can use it to create and manage automations, scripts, configuration, dashboards, and more.

## Repository Layout

```
ha-claude/
├── repository.yaml          # HA add-on repository metadata (name, URL, maintainer)
├── .gitignore
├── CLAUDE.md                # This file
└── claude-code/             # The add-on directory
    ├── CLAUDE.md            # Internal architecture docs for the add-on itself
    ├── config.yaml          # Add-on manifest: options schema, filesystem maps, ingress config
    ├── build.yaml           # Multi-arch base image references (amd64, aarch64)
    ├── Dockerfile           # Container build: installs Claude Code, ttyd, OpenSSH, tmux
    ├── DOCS.md              # User-facing documentation shown in HA add-on store UI
    ├── CHANGELOG.md         # Version history
    ├── icon.png             # 128x128 add-on icon
    ├── logo.png             # 128x128 add-on logo
    └── rootfs/              # Filesystem overlay copied into the container
        └── etc/
            ├── claude/
            │   └── CLAUDE.md    # Default context file for Claude Code (copied to ~/.claude/ on first run)
            ├── cont-init.d/     # Startup scripts (run once at container boot, in order)
            │   ├── 01-claude.sh # Sets up API key, ~/.claude persistence, convenience symlinks
            │   └── 02-ssh.sh    # Conditionally configures and enables SSH
            └── services.d/      # Long-running services managed by s6-overlay
                ├── ttyd/
                │   └── run      # Starts web terminal (ttyd) on port 7681 via tmux
                └── sshd/
                    └── run      # Starts OpenSSH daemon (if ssh_enabled=true)
```

## Architecture

- **Base image**: `ghcr.io/home-assistant/{arch}-base-debian:bookworm` — Debian-based HA image with s6-overlay and bashio. Debian is required because Claude Code's native binary links against glibc (not musl/Alpine).
- **Process management**: s6-overlay (included in the HA base image). `cont-init.d/` scripts run at startup; `services.d/` scripts define supervised long-running processes.
- **Web terminal**: [ttyd](https://github.com/tsl0922/ttyd) serves a browser-based terminal via WebSockets on port 7681, wrapped in a tmux session for reconnect persistence. Exposed through HA Ingress (no extra port needed).
- **SSH**: Optional OpenSSH server for connecting with a local terminal emulator.

## Key Conventions

### HA Add-on Patterns

- **config.yaml**: Defines the add-on's name, slug, options schema, filesystem access (`map:`), ports, and ingress settings. This is the contract between the add-on and HA.
- **bashio**: Shell library available in all HA base images. Used to read add-on options (`bashio::config 'option_name'`), log messages, and interact with the Supervisor API.
- **cont-init.d**: Scripts in this directory run once at container startup (before services). Named with numeric prefixes to control order. Must be executable.
- **services.d**: Each subdirectory is an s6 service. The `run` file is the service entrypoint — it must exec a long-running process. Use `exec sleep infinity` to "disable" a service without causing restart loops.

### Configuration Flow

```
User sets option in HA UI
  → stored in /data/options.json (inside container)
    → bashio::config reads it in cont-init.d scripts
      → written to /etc/profile.d/claude-env.sh (interactive shells)
      → written to /var/run/s6/container_environment/ (s6 services)
        → available as environment variables everywhere
```

## How to Build and Test

### Build locally

```bash
docker build \
  --build-arg BUILD_FROM=ghcr.io/home-assistant/amd64-base-debian:bookworm \
  -t claude-code-test \
  ./claude-code/
```

### Run locally for testing

```bash
docker run -it --rm \
  -p 7681:7681 \
  -e ANTHROPIC_API_KEY=your-key-here \
  claude-code-test
```

Then open http://localhost:7681 for the web terminal.

### Add to Home Assistant as a local add-on

1. Copy the `claude-code/` directory to `/addons/claude-code/` on your HA host
2. In HA: Settings → Add-ons → Add-on Store → (⋮ menu) → Check for updates
3. The add-on will appear under "Local add-ons"

### Add via GitHub repository

1. In HA: Settings → Add-ons → Add-on Store → (⋮ menu) → Repositories
2. Add the URL of this repository
3. Install the Claude Code add-on
