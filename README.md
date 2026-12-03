# Dotfiles

Personal development workstation: **Arch Linux** with Hyprland **Lua** on a Dell XPS 8960. Fedora remains on a separate physical drive as a fallback, with its own Hyprland `.conf`, idle settings, and GTK file chooser.

## Rebuild and verification

- [Arch workstation rebuild guide](docs/ARCH_REBUILD_GUIDE.md) — start here on an installed Arch base. Covers the checkout, packages, shell, configuration deployment, login, backups, and rollback.
- [Rebuild verification checklist](docs/ARCH_REBUILD_VERIFICATION.md) — what was observed on the reference machine, what the read-only checks prove, and what still needs a real login or restore.
- [Fedora and Arch software inventory](docs/Software_Inventory_Fedora_Arch.md) — distro-specific sources and the Fedora fallback procedure.

On an existing Arch installation, run `bash scripts/arch-workstation-postinstall.sh --check` from the repository root for a read-only comparison.

**Checkout matters:** the migration files are present in the working tree but a clone of `5487ef4` does not contain them. That revision’s `install.sh` ignores arguments: even `--dry-run` would perform its old deployment. Check the revision and script as described in the guide before invoking it.

## What owns each step

| Entry point | Responsibility |
|---|---|
| [`bin/install-packages-arch.sh`](bin/install-packages-arch.sh) / [`bin/install-packages-fedora.sh`](bin/install-packages-fedora.sh) | Distro packages, selected third-party sources and user Flatpaks. Both support a package plan. |
| [`bin/install-shell-dependencies.sh`](bin/install-shell-dependencies.sh) | Pinned Oh My Zsh, Powerlevel10k, autosuggestions and syntax highlighting for the regular user. |
| [`install.sh`](install.sh) | Preflight, preview and deploy home configuration. Includes Kitty, tmux, LazyVim, Waybar, Rofi, Dunst, Yazi, Fcitx5/Mozc, Hyprland and the distro-specific portal. On Arch it also deploys backup scripts and unit files; enabling timers is separate. |
| [`scripts/arch-workstation-postinstall.sh`](scripts/arch-workstation-postinstall.sh) | Read-only verification of installed packages and deployed files; session and timer observations are advisory. |

The Moonlander layout, monitor assignments, and wallpaper are tailored to this machine. Boot/storage, login-manager configuration, private credentials, and project databases require separate setup. Additional project workflow notes are in the [development environment documentation](https://github.com/electronbabies/dev-environment-docs).

## Migration records

The [audit follow-up](docs/ARCH_MIGRATION_FILE_AUDIT.md) maps the original `~/code/reports/arch-workstation-audit-2026-12-03.md` to the current checkout. The [dated handoff](docs/ARCH_MIGRATION_HANDOFF_2026-12-03.md) and [original agent brief](docs/ARCH_REBUILD_AGENT_TASK.md) preserve migration history; use the rebuild guide for current commands.
