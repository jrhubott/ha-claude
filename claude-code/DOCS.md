# Claude Code Add-on

Run [Claude Code](https://docs.anthropic.com/claude-code) — Anthropic's AI coding assistant — directly inside Home Assistant. Claude Code gets full access to your HA configuration files so it can help you create automations, write scripts, manage your configuration, and more.

## Features

- **Web terminal** in the HA sidebar — no separate app needed
- **Session persistence** — your terminal session survives browser refreshes
- **Full HA filesystem access** — configuration, add-ons, backups, media, share, ssl
- **Optional SSH access** — connect with your own terminal emulator
- **Persistent settings** — Claude Code's memory and settings survive add-on updates

## Prerequisites

You need an **Anthropic API key** to use Claude Code. Get one at [console.anthropic.com](https://console.anthropic.com).

## Installation

1. Add this repository to Home Assistant:
   - Go to **Settings → Add-ons → Add-on Store**
   - Click the **⋮** menu → **Repositories**
   - Add the URL of this repository

2. Find **Claude Code** in the add-on store and click **Install**

3. Configure the add-on (see Configuration below)

4. Click **Start**

5. Click **Open Web UI** or find **Claude Code** in the sidebar

## Configuration

### Using secrets.yaml (recommended)

Add your API key to `/homeassistant/secrets.yaml`:

```yaml
anthropic_api_key: sk-ant-xxxxxxxxxxxx
```

Then in the add-on configuration, set the API key field to:
```
!secret anthropic_api_key
```

### Direct configuration

You can also paste the API key directly into the **Anthropic API Key** field in the add-on configuration.

### SSH access (optional)

To enable SSH:

1. Set **SSH Enabled** to `true`
2. Set **SSH Port** (default: 22)
3. Add your public key(s) to **SSH Authorized Keys** (one per line)
4. In HA's add-on **Network** tab, map the SSH port to a host port

Connect with:
```bash
ssh root@your-ha-ip -p <port>
```

## Available Paths

Inside the add-on, you have access to these directories (also available as shortcuts in `~/`):

| Path | Contents |
|------|----------|
| `/homeassistant` | Your HA configuration (automations, scripts, config, etc.) |
| `/addon_configs` | Configuration for all installed add-ons |
| `/addons` | Local add-on source code (read-only) |
| `/backup` | HA backups (read-only) |
| `/media` | Media files |
| `/share` | Shared storage between add-ons |
| `/ssl` | SSL/TLS certificates |

## Usage Tips

- **Start Claude Code**: Type `claude` in the terminal
- **Default directory**: The terminal opens in `/homeassistant`
- **Session persistence**: Close and reopen the browser tab — your session continues
- **Shift+Enter**: Submits your prompt to Claude Code

## Customizing Context

The file `~/.claude/CLAUDE.md` (stored persistently at `/addon_configs/self/claude/CLAUDE.md`) gives Claude Code context about your HA setup. You can edit it to add:
- Your common entity IDs
- Room names and areas
- Your preferred automation patterns
- Any conventions you follow

Changes persist across add-on updates.
