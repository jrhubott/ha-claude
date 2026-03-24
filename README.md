# Claude Code — Home Assistant Add-on

A Home Assistant add-on that runs [Claude Code](https://docs.anthropic.com/claude-code) — Anthropic's AI coding assistant — directly inside your Home Assistant instance. Claude Code gets full read/write access to your HA configuration so it can help you create automations, write scripts, manage your configuration, and more.

## Features

- **Web terminal in the HA sidebar** — no separate app needed, powered by [ttyd](https://github.com/tsl0922/ttyd)
- **Session persistence** — terminal session survives browser refreshes via tmux
- **Full HA filesystem access** — `/homeassistant`, `/addon_configs`, `/addons`, `/backup`, `/media`, `/share`, `/ssl`
- **Optional SSH access** — connect with your own terminal emulator using key-based auth
- **Persistent settings** — Claude Code memory and settings stored in `/addon_configs` and survive add-on updates
- **HA context built-in** — pre-configured `CLAUDE.md` gives Claude Code knowledge of your HA environment

## Installation

### Add the repository to Home Assistant

1. Go to **Settings → Add-ons → Add-on Store**
2. Click the **⋮** menu → **Repositories**
3. Add: `https://github.com/jrhubott/ha-claude`
4. Find **Claude Code** in the store and click **Install**

### Configure the add-on

Add your Anthropic API key to `/homeassistant/secrets.yaml`:

```yaml
anthropic_api_key: sk-ant-xxxxxxxxxxxx
```

In the add-on **Configuration** tab, set:

```yaml
anthropic_api_key: !secret anthropic_api_key
```

Click **Start**, then open Claude Code from the HA sidebar.

## Configuration Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `anthropic_api_key` | password | — | Anthropic API key. Supports `!secret`. |
| `ssh_enabled` | bool | `false` | Enable SSH access |
| `ssh_port` | port | `22` | SSH port |
| `ssh_authorized_keys` | list | `[]` | SSH public keys for authentication |

## Building

Requirements: Docker

```bash
git clone https://github.com/jrhubott/ha-claude.git
cd ha-claude

docker build \
  --build-arg BUILD_FROM=ghcr.io/home-assistant/amd64-base-debian:bookworm \
  -t claude-code-test \
  ./claude-code/
```

For aarch64:

```bash
docker build \
  --build-arg BUILD_FROM=ghcr.io/home-assistant/aarch64-base-debian:bookworm \
  -t claude-code-test \
  ./claude-code/
```

## Testing

Create a test options file to simulate the HA Supervisor configuration:

```bash
cat > /tmp/test-options.json << 'EOF'
{
  "anthropic_api_key": "sk-ant-xxxxxxxxxxxx",
  "ssh_enabled": false,
  "ssh_port": 22,
  "ssh_authorized_keys": []
}
EOF
```

Run the container:

```bash
docker run -it --rm \
  -p 7681:7681 \
  -v /tmp/test-options.json:/data/options.json \
  claude-code-test
```

Open **http://localhost:7681** in your browser. You should see a terminal. Type `claude` to start Claude Code.

### Testing SSH

```bash
cat > /tmp/test-options.json << 'EOF'
{
  "anthropic_api_key": "sk-ant-xxxxxxxxxxxx",
  "ssh_enabled": true,
  "ssh_port": 22,
  "ssh_authorized_keys": ["ssh-ed25519 AAAA... your-key"]
}
EOF

docker run -it --rm \
  -p 7681:7681 \
  -p 2222:22 \
  -v /tmp/test-options.json:/data/options.json \
  claude-code-test
```

Connect via SSH:

```bash
ssh root@localhost -p 2222
```

## Repository Structure

```
ha-claude/
├── repository.yaml              # HA add-on repository metadata
├── README.md                    # This file
├── CLAUDE.md                    # Developer docs (project layout, conventions, build instructions)
└── claude-code/                 # The add-on
    ├── CLAUDE.md                # Internal architecture reference
    ├── config.yaml              # Add-on manifest (options schema, filesystem maps, ingress)
    ├── build.yaml               # Multi-arch base image references
    ├── Dockerfile               # Container build definition
    ├── DOCS.md                  # User docs (displayed in HA add-on UI)
    ├── CHANGELOG.md             # Version history
    └── rootfs/etc/
        ├── claude/CLAUDE.md     # Default HA context file for Claude Code
        ├── cont-init.d/
        │   ├── 01-claude.sh     # API key setup, ~/.claude persistence, symlinks
        │   └── 02-ssh.sh        # SSH host keys, sshd_config, authorized_keys
        └── services.d/
            ├── ttyd/run         # Web terminal service (port 7681)
            └── sshd/run         # SSH service (conditional)
```

## How It Works

The add-on runs as a Docker container managed by the HA Supervisor. On startup:

1. **`01-claude.sh`** reads the API key from add-on config and exports it as `ANTHROPIC_API_KEY`, symlinks `~/.claude` to persistent storage in `/addon_configs`, and creates convenience symlinks to HA directories in `/root/`
2. **`02-ssh.sh`** generates persistent SSH host keys and writes `sshd_config` (only if SSH is enabled)
3. **ttyd** starts on port 7681 inside a tmux session — the HA Ingress proxy forwards browser connections to it
4. **sshd** starts if enabled, otherwise sleeps

The terminal runs `bash --login` which sources `/etc/profile.d/` ensuring `ANTHROPIC_API_KEY` and `PATH` are set. Connecting to the web terminal drops you directly into `/homeassistant`.

## License

MIT
