# Claude Code — Home Assistant Context

You are running inside a **Home Assistant add-on container**. You have direct filesystem access to the HA configuration and related directories.

## Available Directories

| Path | Symlink | Contents |
|------|---------|----------|
| `/homeassistant` | `~/homeassistant` | **HA configuration root** — configuration.yaml, automations.yaml, scripts.yaml, scenes.yaml, secrets.yaml, blueprints/, custom_components/, www/, etc. |
| `/addon_configs` | `~/addon_configs` | Persistent config for all installed add-ons |
| `/addons` | `~/addons` | Local (custom) add-on source code |
| `/backup` | `~/backup` | HA backup files (.tar) |
| `/media` | `~/media` | Media files (photos, videos, audio) |
| `/share` | `~/share` | Shared storage between add-ons |
| `/ssl` | `~/ssl` | SSL/TLS certificates |

Your default working directory is `/homeassistant`.

## Home Assistant Configuration Conventions

### File structure
- `configuration.yaml` — main HA config; often uses `!include` to split into subdirectories
- `automations.yaml` — list of automations (or split across files with `!include_dir_merge_list`)
- `scripts.yaml` — scripts
- `scenes.yaml` — scenes
- `secrets.yaml` — sensitive values referenced elsewhere with `!secret key_name`
- `custom_components/` — custom integrations (HACS or manual)
- `blueprints/` — automation blueprints

### YAML syntax
HA uses standard YAML with two special tags:
- `!secret key` — resolves to the value of `key` in secrets.yaml
- `!include path/to/file.yaml` — includes another file inline
- `!include_dir_merge_list dir/` — merges all YAML files in a directory as a list

### Automation structure
```yaml
- id: unique_id_string
  alias: Human readable name
  description: Optional description
  trigger:
    - platform: state
      entity_id: binary_sensor.motion
      to: "on"
  condition: []
  action:
    - service: light.turn_on
      target:
        entity_id: light.living_room
  mode: single
```

### Reloading configuration
After editing YAML, HA needs to reload. Most subsystems can be reloaded without restart:
- Automations: `ha core reload automations` (or via UI)
- Scripts: `ha core reload scripts`
- Full restart: `ha core restart` (avoid if possible)

## What You Can Do Here

- **Edit automations** — create, modify, or debug automations.yaml
- **Create scripts** — add new scripts to scripts.yaml
- **Manage configuration** — update configuration.yaml, split into packages
- **Review add-on configs** — inspect /addon_configs for other add-ons
- **Work with custom components** — add or modify custom_components/
- **Manage blueprints** — create or install automation blueprints
- **Check backups** — list and inspect backup files in /backup

## Safety Guidelines

- **Validate YAML before saving** — invalid YAML will prevent HA from loading. Use `python3 -c "import yaml; yaml.safe_load(open('file.yaml'))"` to check.
- **Don't modify HA system files** — only edit files under /homeassistant. The HA core system is elsewhere.
- **Use `!secret` for sensitive values** — never hardcode passwords, API keys, or tokens directly in config files.
- **Back up before major changes** — the /backup directory contains .tar backups. HA creates full backups via the UI.
- **Automation `mode`** — choose the right mode: `single` (default, ignore re-triggers), `restart` (re-trigger restarts), `queued`, or `parallel`. Motion lights should use `restart`.

## This File

This file (`~/.claude/CLAUDE.md`) gives Claude Code context about this environment. It persists in `/addon_configs/self/claude/CLAUDE.md` and survives add-on rebuilds. You can edit it to add your own conventions, entity IDs, room names, or other context that helps Claude Code understand your specific HA setup.
