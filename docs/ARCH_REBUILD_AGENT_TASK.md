# Reconcile EVERY relevant installer script and Markdown guide — agent task

**Historical task brief, not a current work order.** The [Arch rebuild guide](ARCH_REBUILD_GUIDE.md) is the operator procedure. The [verification checklist](ARCH_REBUILD_VERIFICATION.md) and [audit follow-up](ARCH_MIGRATION_FILE_AUDIT.md) track evidence and open items. The original scope below records why the migration was undertaken; it does not authorize changing a live machine.

The brief started from the [migration handoff](ARCH_MIGRATION_HANDOFF_2026-12-03.md), not an OS reinstall or a request to redo working fixes.

## Safety and scope

1. Inventory the actual repository and any clearly related rebuild/docs paths. Read current files rather than assuming their structure, names, or content. Identify the canonical entrypoint, helper scripts, package manifests, symlink logic, systemd unit/timer files, and Arch/Fedora guides. Do not touch unrelated software projects. If this checkout is a git repo, show `git status --short` *before* editing. Do not overwrite uncommitted work.
2. Produce a plan with a file-by-file table: source path, purpose, proposed change, and why. Work from the current running system and handoff facts. Mark anything not actually verified as pending. Do not manufacture project paths or documentation that wasn't found.
3. Update the **functional installer/rebuild scripts**, not just prose comments, to reproducibly provision all **confirmed** required packages, configs, and startup behavior. Follow established project structure and avoid duplicate autostart, conflicting packages or services, and hard-coded absolute user paths when `$HOME` or script relative paths will work. Keep each operation idempotent.
4. Update **all relevant Arch Markdown docs** in place with exact current commands and tests; preserve the **Fedora reference** docs rather than rewriting Fedora into Arch. Provide crosslinks/indices where helpful; do not append the entire handoff indiscriminately to every Markdown file.
5. For changes to Hyprland Lua, Hypridle, systemd, greetd, PAM, disk mounts, or backups: inspect existing live versions and trace existing build/deploy mechanism. Avoid conflicting duplicates. Never change the partitions, disks, EFI, PAM, greetd autologin, keyring password, backup repositories, or secrets on speculation.
6. Verify syntax (`bash -n`/`shellcheck` if present, `luac -p` if compatible and available), shellscript idempotency, filename refs, and README links. Show a meaningful `git diff` and a verification checklist. Don't do automatic Git commits without approval.

## Original migration requirements

- Arch Hyprland Lua only; preserve `render.cm_auto_hdr = 0` as the confirmed fix for 3-second fullscreen lag. No speculative changes to NVIDIA, animations, or display mode.
- `hl.on("hyprland.start", ...)` launches user Flatpaks `org.signal.Signal` and `com.slack.Slack` and existing rules send them to workspace 5; already reboot-verified. Keep Kitty on workspace 6, Fcitx5, Waybar, Dunst, Nextcloud, swaybg wallpaper, and clipboard watchers as configured. The audited Arch Lua no longer starts Kanshi.
- `hypridle.conf` uses 600s lock, 900s DPMS-off with Lua dispatcher and DPMS-on after resume, and 1800s suspend. All three scheduled stages were subsequently user-verified on the reference workstation; retest them on a rebuild.
- Zsh `unsetopt beep`, no forced Kitty settings file needed.
- Fcitx5/Mozc packages (`fcitx5`, `fcitx5-mozc`, `fcitx5-gtk`, `fcitx5-qt`, `fcitx5-configtool`), GTK/Qt/Wayland environment, and Ctrl+Space toggling English ↔ Hiragana; **Ctrl+Shift+Space Katakana is unresolved**. Moonlander user aims to avoid Alt shortcuts.
- `gnome-keyring`, `libsecret`, `seahorse` and Secret Service for Nextcloud. Encrypted Login keyring setup is a one-time interactive per-user step. Reboot persistence was subsequently user-verified on Arch with manual unlock; greetd initial_session autologin bypasses password authentication. Do NOT insert arbitrary PAM rules, disable keyring encryption, or automatically change greetd settings.
- Preserve Fedora bootability and offline backups; avoid modifying unrelated drives. Keep KeePassXC, Nextcloud vault sync, restic/DB backup tasks, verify units and timers before claiming they work on Arch.
- Preserve the six-workspace Moonlander layout and temporary numeric workspaces. Include validation tests for normal desktop apps, clipboard, input, audio, screens, suspend/resume, and development tools.
- **Development migration:** OpenCode is now an official Arch development-profile package. Workmux, SSH/GitHub enrollment, repo sync and MySQL restore remain separate checklist steps, not destructive auto-restores. Do not install SQLite as LangLife dev database.

## Deliverables

- Updated actual scripts/package lists/config deploy logic and related Markdown docs in the right location.
- A concise `docs/ARCH_REBUILD_VERIFICATION.md` with validated vs pending steps and manual steps (keyring unlock, authentication, backup verification, testing idle).
- File-by-file change summary, `git diff --stat`, and results of syntax checks.
- No secrets in output, no destructive disk operations, no forced reboot.

## Sources for technical syntax / security

- Hyprland Lua config: https://wiki.hypr.land/configuring/core/config-options/
- Hyprland autostart: https://wiki.hypr.land/configuring/core/autostart/
- Arch GNOME Keyring: https://wiki.archlinux.org/title/GNOME/Keyring
- Arch greetd auto-login: https://wiki.archlinux.org/title/Greetd
