# Changelog

## [1.0.1] - 2026-03-24

### Fixed
- Claude Code installer now runs with `bash` instead of `sh` to fix syntax error on install

## [1.0.0] - 2026-03-24

### Added
- Initial release
- Web terminal via ttyd exposed through HA Ingress
- SSH access with key-based authentication (optional)
- Claude Code installed via official Anthropic installer
- Persistent `~/.claude` configuration stored in `/addon_configs/self/claude/`
- Default `CLAUDE.md` context file for Claude Code with HA-specific guidance
- Access to /homeassistant, /addon_configs, /addons, /backup, /media, /share, /ssl
- Convenience symlinks in home directory for all HA directories
- API key configuration via add-on options (supports `!secret`)
- tmux session persistence across browser reconnects
- Support for amd64 and aarch64 architectures
