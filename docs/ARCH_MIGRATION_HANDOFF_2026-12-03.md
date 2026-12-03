# Arch Workstation Migration — Handoff

**Historical handoff, with dated corrections.** Use the [Arch rebuild guide](ARCH_REBUILD_GUIDE.md) for current commands and the [verification checklist](ARCH_REBUILD_VERIFICATION.md) for tested vs pending behavior. The [audit follow-up](ARCH_MIGRATION_FILE_AUDIT.md) explains which findings have since been addressed in the working tree.

**Snapshot:** 2026-12-03 (JST). **Current machine:** Dell XPS 8960, NVIDIA RTX 4080, Intel UHD 770, three 1440p monitors. **User:** `electronbabies` on Arch. **Goal:** Arch becomes the normal daily workstation; Fedora remains intact and bootable as fallback. This document preserves observed behavior, not a claim that every item is finished.

## Non-negotiable constraints

- **Preserve Fedora and the backups.** An early snapshot assigned the NVMe device names the other way round. The 1 TB KIOXIA holds Arch; the 2 TB Predator is the Fedora fallback; the 2 TB Seagate is the mounted backup drive, not spare space. Always re-check model, UUID/PARTUUID, ESP and mounts. Ignore the tiny SCARLETT hardware storage device. Arch is already installed and booting.
- **Japanese input is a primary daily requirement.** It must work in Brave, Kitty, Neovim, and Qt/GTK applications. Do not treat it as optional.
- **One reproducible rebuild**, consolidating every relevant Arch script and Markdown guide, while preserving Fedora reference documentation. No blind global substitutions or wholesale rewrites. Take backups, review diffs, and test syntax before applying modifications.
- Current configuration uses Hyprland **Lua** (`~/.config/hypr/hyprland.lua`), while **Hypridle still uses its own INI-style** `~/.config/hypr/hypridle.conf`.
- Keep the user's existing Moonlander workflow, three monitors, wallpapers, workspace layout, KeePassXC, Nextcloud files, and existing accounts. No stored passwords or tokens in scripts/docs.

## Workstation observations and test results

### Hyprland, graphics, and fullscreen

- Arch Hyprland **0.57.2** (Nov 9 2026 build); NVIDIA RTX 4080 with `nvidia-open`/`nvidia-utils` **620.73.04**. `nvidia-smi` showed Hyprland running on the GPU and `lspci -k` showed the `nvidia` kernel driver. Intel UHD 770 also has `i915` loaded. **Do not reinstall NVIDIA drivers as a speculative fix.**
- **FIX CONFIRMED:** ~3-second delay entering fullscreen (including Super+F on an ordinary window) was caused by automatic HDR mode switching. This temporary command eliminated the lag:
  ```sh
  hyprctl eval 'hl.config({ render = { cm_auto_hdr = 0 } })'
  ```
  User then added the following to `~/.config/hypr/hyprland.lua`, ran `hyprctl reload`, and confirmed fullscreen remained responsive:
  ```lua
  hl.config({ render = { cm_auto_hdr = 0 } })
  ```
  Preserve this in the final Lua config and rebuild script. It is the smallest verified fix; disabling animations was *not* the solution.
- Three-monitor Hyprland workspace setup, Waybar, Rofi, wallpaper, Dunst, native Brave, audio, Kitty, tmux, Zsh, LazyVim, Yazi file uploads, screenshots, KeePassXC, and Nextcloud desktop installation were previously working.

### Hyprland autostart and workspaces

- Main Lua `hl.on("hyprland.start", function() ... end)` block was at approximately line 516. It launches Waybar, Dunst, Hypridle, Fcitx5, Nextcloud, swaybg wallpaper, text/image cliphist watchers, and Kitty on workspace 6. Existing launch conditions sometimes check `command -v`.
- Slack and Signal were **already installed as per-user Flatpaks**, not pacman executables:
  - `com.slack.Slack` (observed version 4.53.280)
  - `org.signal.Signal` (observed version 8.36.0)
- **FIX CONFIRMED BY REBOOT:** added **inside the existing start callback**, after the Kitty command:
  ```lua
  hl.exec_cmd("flatpak run org.signal.Signal")
  hl.exec_cmd("flatpak run com.slack.Slack")
  ```
  Both now autostart. Existing window rules send both to **workspace 5**. Do not create a second startup callback unnecessarily.
- Moonlander F13–F18 workspace binding map: F13→5, F14→6, F15→3, F16→4, F17→1, F18→2. Shift+same key moves the active window. Super+1..0 focuses workspace 1..10; Super+Shift+1..0 moves window. `0` maps to workspace 10. Accidentally moving windows to 8 and 10 explained temporary workspaces; not a bug. Super+mouse wheel cycles existing workspaces.
- **Kanshi:** the audit found no running daemon or user config. Current Arch Lua has no Kanshi autostart and Arch Hypridle does not call `kanshictl reload`. The Fedora config is separate.

### Hypridle and sleep

- Hypridle starts at session login (`pgrep -a hypridle` returned PID 1265 after reboot). The systemd *user service* was inactive because it is started directly by Hyprland; that alone is not an error.
- `~/.config/hypr/hypridle.conf` after updates:
  ```ini
  general {
      lock_cmd = pidof hyprlock || hyprlock
      before_sleep_cmd = loginctl lock-session
      after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
  }
  listener {
      timeout = 600
      on-timeout = loginctl lock-session
  }
  listener {
      timeout = 900
      on-timeout = hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })'
      on-resume = sleep 1 && hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
  }
  listener {
      timeout = 1800
      on-timeout = systemctl suspend
  }
  ```
- `systemd-inhibit --list` reported only `delay` (not `block`) entries for NetworkManager, UPower, Brave, and Hypridle; no active `no-sleep` inhibitor was listed at the time.
- **December 3 follow-up:** the user verified manual password unlock, the 10-minute idle lock, the 15-minute display shutdown, and 30-minute suspend/resume. Manual DPMS shutdown and wake also worked with both wake options enabled. See the [verification checklist](ARCH_REBUILD_VERIFICATION.md) for future installations.

### Zsh / Kitty

- The terminal bell fix was user-confirmed. `unsetopt beep` is in `.zshrc`; the checkout also now has `.config/kitty/kitty.conf` with `enable_audio_bell no`.
- Terminal copy/paste behavior still needs investigation; avoid confusing this with the now-fixed Zsh bell.

### Japanese: Fcitx5 + Mozc

- Fcitx5 was running but `fcitx5-configtool` GUI package was initially missing. Install/verify: `fcitx5`, `fcitx5-mozc`, `fcitx5-gtk`, `fcitx5-qt`, `fcitx5-configtool`. Keep the GTK/Qt/Wayland integration and Hyprland startup/settings. Current English (US) and Mozc input methods should persist.
- **CONFIRMED:** Ctrl+Space toggles English ↔ Hiragana; Japanese typing worked in Brave and continued working after reboot.
- **UNRESOLVED / NOT BLOCKING:** user prefers Ctrl+Shift+Space for *on-demand full-width katakana conversion while composing Japanese*, instead of the initial suggestion Ctrl+Alt+Space. It did not work despite clearing Fcitx5 forward/backward enumeration shortcuts and tentative Mozc keymap edits; further diagnosis is intentionally deferred. F7 was not useful in their setup. Do not falsely claim this is configured.
- User intends to largely remove **Alt** from their ZSA Moonlander layout. Avoid Alt-dependent shortcuts. The current main IME shortcut should remain Ctrl+Space, not a three-way English/Hiragana/Katakana cycle.

### Nextcloud credential persistence / keyring (most recent issue)

- Nextcloud was repeatedly requiring browser authorization after each reboot. Existing account and sync folder were retained; *do not remove the account or synced files*.
- Root cause candidate: the Arch session initially had `libsecret` but **no `gnome-keyring` or KWallet** and no active `org.freedesktop.secrets` D-Bus owner.
- Installed **gnome-keyring** and **seahorse**. GNOME Keyring provides `org.freedesktop.secrets` through its user daemon/socket. The user created an encrypted Login keyring, unlocked it and enrolled Nextcloud.
- **Subsequently user-verified across a full reboot:** after manual keyring unlock, Nextcloud retains authentication without repeated browser authorization. Recheck this on a fresh installation as a regression test.
- Login manager is **greetd with automatic login** via `/etc/greetd/config.toml`:
  ```toml
  [terminal]
  vt = 1
  [default_session]
  command = "agreety --cmd start-hyprland"
  user = "greeter"
  [initial_session]
  command = "start-hyprland"
  user = "electronbabies"
  ```
  `/etc/pam.d/greetd` includes `system-local-login` but **no** `pam_gnome_keyring` lines. greetd `initial_session` skips password authentication, so simply adding the usual PAM password-unlock lines is *not* a complete solution. Do not blindly edit PAM, change autologin, set an empty keyring password, or store the keyring password in plaintext. Current expected secure compromise: one manual **keyring unlock prompt** after boot if needed, **without** opening Seahorse or reauthorizing Nextcloud. Seahorse is only a management GUI, not an application that must autostart. Do not manually re-lock the keyring during the normal session.

## Remaining priorities (in recommended order)

1. **Nextcloud:** preserve the verified encrypted-keyring/manual-unlock workflow when rebuilding. Leave greetd autologin unless the user explicitly chooses otherwise.
2. **Hypridle:** repeat the verified 10/15/30-minute sequence on a rebuild, without an active idle inhibitor.
3. **Clipboard / terminal:** fresh-login retention and scratch terminal hide/restore still need testing. Scratch launch and all four Yazi directory shortcuts were user-verified.
4. **Startup and polish:** check optional apps, Super+O vault notes, backup schedules and disk mounts after login. Spotify/Gmail are lazy launches on Arch.
5. **Development:** official `extra/opencode` is installed and included in the development profile. Workmux, workspace syncing, SSH/GitHub access and project restores remain separate. Use **MySQL, not SQLite**, for LangLife. A previous dump held 142 tables (~396 MB); validate the chosen dump and application files in isolation.
6. **Rebuild proof:** the working tree now contains package, shell and deployment scripts. A complete clean revision, an actual fresh install, Fedora compatibility and an Arch restore drill still need verification.

## Known paths and commands

- The repository is `~/code/dotfiles`. The [current guide](ARCH_REBUILD_GUIDE.md) identifies the checked package, deployment and verification entry points.
- Lua: `~/.config/hypr/hyprland.lua` ; Hypridle: `~/.config/hypr/hypridle.conf` ; shell: `~/.zshrc` ; greetd: `/etc/greetd/config.toml` ; PAM: `/etc/pam.d/greetd`.
- Screensaver review: `pgrep -a hypridle`, `cat ~/.config/hypr/hypridle.conf`, `systemd-inhibit --list --no-pager`.
- Secret Service review: `systemctl --user status gnome-keyring-daemon.service gnome-keyring-daemon.socket --no-pager`, `busctl --user list | grep org.freedesktop.secrets`.
- Flatpak verification: `flatpak list --app | grep -Ei 'slack|signal'`.
- Live Hyprland config update is `hyprctl reload`; `hyprland.start` callbacks run on session startup, **not on reload**.

## Mistakes to avoid on continuation

- `command -v signal-desktop` returning nothing did **not** mean Signal was uninstalled: it was a Flatpak. Do not reinstall duplicate instances.
- `pacman -QsE` is invalid; use `pacman -Qs` or `pacman -Q | grep ...`.
- Zsh `NOMATCH` means unmatched globs such as `~/.local/share/applications/*.desktop` produce an error. Use `find`, quoted patterns, or `(N)` in interactive Zsh.
- `pgrep -a hypridle` returning a PID means it **is** running, even if its systemd user service says inactive.
- **Disabling** automatic HDR switching was the verified fullscreen fix.
- `systemd-inhibit` only lists systemd inhibitors; Wayland idle inhibitors (e.g., video playback) are a separate mechanism.
- The requested katakana shortcut is still unverified; see the [checklist](ARCH_REBUILD_VERIFICATION.md) for the dated power-management results.

## Continuing the migration

Use the verification checklist to record new results. Preserve Fedora, the Moonlander layout, working Japanese input, Nextcloud's encrypted keyring and the confirmed HDR fix. Keep “installed”, “configured”, “running” and “tested after reboot” distinct.
