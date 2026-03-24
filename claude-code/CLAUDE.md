# Claude Code Add-on — Internal Architecture

This document describes how the add-on works internally. It is intended for developers modifying the add-on itself (not for users of the add-on — see DOCS.md for that).

## Container Lifecycle

The HA Debian base image uses **s6-overlay** as PID 1. The boot sequence is:

```
Container starts
  → s6-overlay runs /etc/cont-init.d/ scripts in lexicographic order
      → 01-claude.sh   (API key, ~/.claude persistence, symlinks)
      → 02-ssh.sh      (SSH host keys, sshd_config, authorized_keys)
  → s6-overlay starts /etc/services.d/ services in parallel
      → ttyd/run       (web terminal, always running)
      → sshd/run       (SSH daemon, or `sleep infinity` if disabled)
```

`config.yaml` sets `init: false` which tells the HA Supervisor to not run its own init — s6-overlay handles everything.

## Process Management

Services are defined in `rootfs/etc/services.d/`. Each service directory has a `run` file that must `exec` a long-running process (s6 restarts it if it exits).

| Service | Process | When running |
|---------|---------|--------------|
| `ttyd` | `ttyd ... tmux new-session -A -s claude bash --login` | Always |
| `sshd` | `/usr/sbin/sshd -D -e` | Only if `ssh_enabled: true` |

When SSH is disabled, `sshd/run` execs `sleep infinity` to keep s6 satisfied without spawning sshd.

## API Key Flow

```
User configures add-on in HA UI
  → Written to /data/options.json inside container
    → 01-claude.sh reads it: bashio::config 'anthropic_api_key'
      → /etc/profile.d/claude-env.sh       ← login shells (bash -l, SSH)
      → /var/run/s6/container_environment/ ← s6 services (via with-contenv)
```

The `#!/usr/bin/with-contenv bashio` shebang in service scripts injects the s6 container environment (including ANTHROPIC_API_KEY) before running.

## Persistence Model

Two directories need to survive container rebuilds:

| Data | Host path | Container path |
|------|-----------|----------------|
| Claude Code config/memory | `/addon_configs/self/claude/` | `~/.claude` (symlink) |
| SSH host keys | `/addon_configs/self/sshd/` | `/etc/ssh/sshd_config` references these |

`/addon_configs/self` is the HA Supervisor's persistent volume for this specific add-on (identified by its slug `claude-code`). It survives add-on updates and rebuilds.

On first boot, `01-claude.sh`:
1. Creates `/addon_configs/self/claude/`
2. Symlinks `~/.claude` → `/addon_configs/self/claude/`
3. Copies `/etc/claude/CLAUDE.md` to `~/.claude/CLAUDE.md` if it doesn't already exist

## Filesystem Layout Inside Container

```
/homeassistant          ← HA config dir (config:rw map)
/addon_configs          ← all add-on configs (all_addon_configs:rw map)
  └── self/             ← this add-on's persistent storage
      ├── claude/       ← symlinked from ~/.claude
      └── sshd/         ← SSH host keys
/addons                 ← local add-on source (addons:ro map)
/backup                 ← HA backups (backup:ro map)
/media                  ← media files (media:rw map)
/share                  ← shared storage (share:rw map)
/ssl                    ← SSL certs (ssl:ro map)
/data                   ← add-on internal storage (always available, not mapped)
/root/
  ├── homeassistant → /homeassistant   (convenience symlink)
  ├── addon_configs → /addon_configs   (convenience symlink)
  ├── addons → /addons                 (convenience symlink)
  ├── backup → /backup                 (convenience symlink)
  ├── media → /media                   (convenience symlink)
  ├── share → /share                   (convenience symlink)
  ├── ssl → /ssl                       (convenience symlink)
  └── .claude → /addon_configs/self/claude  (persistence symlink)
```

## Web Terminal Details

- **ttyd** listens on port 7681 (matches `ingress_port` in config.yaml)
- HA Ingress proxies `https://<ha>/api/hassio_ingress/<token>/` → `http://container:7681/`
- The Supervisor handles path rewriting, so **no `--base-path` flag is needed on ttyd**
- WebSocket connections are also proxied by Ingress (required for ttyd)
- Sessions run inside **tmux** (`tmux new-session -A -s claude`) — reconnecting reattaches to the existing session rather than starting a new one
- The shell is `bash --login`, which sources `/etc/profile.d/` including `claude-env.sh` (API key) and `local-bin.sh` (PATH)

### Shift+Enter

Claude Code uses Shift+Enter to submit prompts. ttyd uses **xterm.js** as its terminal frontend. xterm.js correctly forwards Shift+Enter as a distinct key sequence when the terminal is in kitty keyboard protocol mode or has proper key event handling.

If Shift+Enter does not work, the fix is to configure the `TERM` environment variable appropriately or add a custom xterm.js key binding. The tmux `new-session` command passes through the key sequence to the underlying shell/claude process.

## SSH Details

- SSH is optional — disabled by default (`ssh_enabled: false`)
- Authentication is **key-only** (`PermitRootLogin prohibit-password`, `PasswordAuthentication no`)
- Host keys are generated once and persisted in `/addon_configs/self/sshd/` so the server fingerprint doesn't change across rebuilds
- Authorized keys are read from the `ssh_authorized_keys` add-on option and written to `/root/.ssh/authorized_keys` at startup
- SSH sessions get a login shell so `ANTHROPIC_API_KEY` and `PATH` are set via `/etc/profile.d/`

## How to Modify

### Add a new config option
1. Add default to `options:` in `config.yaml`
2. Add type to `schema:` in `config.yaml`
3. Read it in the appropriate `cont-init.d` script with `bashio::config 'option_name'`

### Add a new service
1. Create `rootfs/etc/services.d/<name>/run`
2. Make it executable (`chmod +x`)
3. It will start automatically — s6 manages it

### Change the Claude Code version
The installer installs the latest stable version. To pin a version, modify the Dockerfile to use a specific version URL or pass a version flag to the installer.

### Update the default CLAUDE.md context
Edit `rootfs/etc/claude/CLAUDE.md`. Note: it is only copied to persistent storage on first run, so existing users won't automatically get updates. To force an update, delete `/addon_configs/self/claude/CLAUDE.md` and restart the add-on.
