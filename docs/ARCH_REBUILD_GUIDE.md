# Rebuild the Arch development workstation

Start with a **bootable Arch installation**, network access, Git, Bash, and a regular user with working `sudo`. This is the procedure for bringing that installation up to the reference desktop. The [verification checklist](ARCH_REBUILD_VERIFICATION.md) distinguishes working behavior on the original machine from tests still owed on a rebuild. For Fedora use the [separate procedure](Software_Inventory_Fedora_Arch.md#fedora-fallback).

## 1. Identify the machine and recovery media

On the reference XPS 8960, the 1 TB KIOXIA holds the Arch ESP (`/boot`) and LUKS/Btrfs root and home; the 2 TB Predator NVMe holds Fedora. The 2 TB Seagate SATA drive is the **active ext4 backup disk** at `/mnt/wks-backup`. Device names changed during migration. Identify roles by model, size, filesystem UUID/PARTUUID and actual mount; never select an install target by an old `/dev/nvme…` or `/dev/sd…` name.

```bash
lsblk -o NAME,MODEL,SIZE,FSTYPE,UUID,PARTUUID,MOUNTPOINTS
findmnt --mountpoint /
findmnt --mountpoint /boot
findmnt --mountpoint /mnt/wks-backup
```

The reference base uses systemd-boot, `sd-encrypt` in mkinitcpio, Intel microcode, Intel i915 and `nvidia-open`/`nvidia-utils` for the RTX 4080. Provision the appropriate base and a recovery login separately. These scripts neither partition disks, change EFI/fstab/PAM, nor mount Fedora. Keep the backup repository and its recovery credentials independently accessible.

## 2. Obtain the complete checkout

Use `~/code/dotfiles`: the wallpaper, shell PATH and Arch backup source list expect that location. Hyprlock also names the reference account’s absolute wallpaper path and centers its password field on `DP-1`; review both on different hardware or under another username.

Use a reviewed copy **including** the migration files. As of 2026-12-03, `HEAD` at `5487ef4` lacks the Arch Lua file, package scripts, chooser wrapper, backup units and other inputs. A rebuild today needs the working-tree files as well. Once a complete revision is published, `git clone https://github.com/electronbabies/dotfiles.git ~/code/dotfiles` avoids requiring restored SSH keys; a private repository still requires access.

The `install.sh` in `5487ef4` ignores command-line flags. **Do not run even `install.sh --help` or `--dry-run` on that old revision.** Inspect first:

```bash
cd ~/code/dotfiles
git status --short
git ls-tree -r --name-only HEAD -- install.sh bin/ scripts/ systemd/user/ .config/hypr/ .config/xdg-desktop-portal-termfilechooser/
git diff -- install.sh
grep -nE 'DRY_RUN|--dry-run|Preflight failed' install.sh
```

Confirm the actual working `install.sh` has the distribution manifest, required-source preflight, and a dry-run branch that exits before deployment. A local link into the working tree can function even if its source will not be in a clone.

## 3. Packages, then shell dependencies

Preview the complete reference profile from the repo root; this only prints the requested sets:

```bash
bash bin/install-packages-arch.sh all --brave --yay --dry-run
```

On the **intended rebuild target**, after reviewing the plan and AUR sources:

```bash
bash bin/install-packages-arch.sh all --brave --yay
bash bin/install-shell-dependencies.sh
```

- `desktop` installs Hyprland, Fcitx5/Mozc and toolkit modules, GNOME Keyring, Seahorse, Yazi, Zenity, ksnip, backup tools and the other desktop dependencies. It requires the AUR backend `xdg-desktop-portal-termfilechooser-hunkyburrito-git`.
- `development` adds build tools, PHP/Composer, JS, Podman, Android tools and **official Arch `extra/opencode`**. `flatpaks` installs Signal, Slack, Obsidian and Spotify from Flathub **for this user**. `all` includes all three profiles. Steam is deliberately excluded.
- Native Brave (`brave-bin`) is opt-in with `--brave`. With an existing reviewed `paru` or `yay`, omit `--yay`; that flag authorizes bootstrapping `yay` if absent. Give an explicit profile when combining these flags: `--yay` or `--brave` alone is an AUR-only request. Official package transactions use `pacman -Syu --needed` and can upgrade the system.
- Run both scripts as the regular user. The shell script installs pinned revisions of Oh My Zsh, Powerlevel10k and the two Zsh plugins into `~/.oh-my-zsh`. It preserves existing installations and warns on mismatches. It has **no dry-run mode**. Select Zsh as the account shell separately if needed. LazyVim’s first launch still needs network access and native build tools.

## 4. Deploy home configuration

With the **reviewed current** installer, preview targets before applying:

```bash
bash install.sh --dry-run
```

If the plan is correct for this account, run `bash install.sh`. It targets `$HOME/.config`, checks required inputs and executables, and refuses unexpected directory symlinks at the locations it needs to split.

| Managed targets | Deployment |
|---|---|
| Kitty, Neovim, Waybar, Rofi, Dunst, Yazi; Bash, Zsh, tmux, Powerlevel10k | Shared app directories or individual home files are linked to the checkout. Keep the checkout in place. |
| Hyprland, idle, lock, Fcitx5 and portals | Individual files. Arch gets `hyprland.lua`, Arch `hypridle.conf`, `hyprlock.conf`, the portal preference and executable chooser wrapper. Only the selected Fcitx5 files are deployed; Mozc learning data is private. |
| F19, OpenCode, backups | Links the screenshot helper, global agent instructions and report helper. Arch backup scripts are **copies with mode `0700`**. The four backup service/timer files and the on-demand `no-sleep.service` are linked, not enabled. |

A real configuration directory keeps unrelated siblings when individual files are deployed. An old whole-directory link to this checkout is backed up and replaced by a directory containing the selected files. Check for local-only files previously exposed through that link. Whole-app replacements are backed up as a unit.

**Rollback:** The installer prints the private `~/.dotfiles-backup/<timestamp>-<pid>/` directory if it displaced anything; paths under it mirror paths under `$HOME`. Record that directory and the deployment output. For an affected target, inspect its type and `readlink` before moving the new target aside and restoring the corresponding saved entry. A saved symlink is a link, not an independent copy of its contents. Restore a converted parent-directory link as a unit. A newly created target may have no old entry. Individual replacements are staged, but an entire run is not one transaction; after an interruption inspect earlier targets before retrying.

## 5. Login, desktop and accounts

**Host setup, after deployment:** arrange working networking and a TTY fallback before enabling the intended display manager. On this host `NetworkManager.service` and `greetd.service` are enabled. For a fresh target, review `/etc/greetd/config.toml`: `[terminal]` uses VT 1; `[default_session]` runs `agreety --cmd start-hyprland` as `greeter`; `[initial_session]` runs `start-hyprland` as **the actual workstation user**. Once reviewed, `sudo systemctl enable NetworkManager.service greetd.service` selects them for subsequent boot. Do not enable a competing display manager. The dotfiles installer does not perform this step.

- Hyprland starts Waybar, Dunst, Hypridle, Fcitx5, Nextcloud, swaybg, text/image clipboard watchers, plain Kitty on workspace 6, and the Signal/Slack Flatpaks on workspace 5. `hyprland.start` runs at login; reloading config is not a login test. No Arch Kanshi daemon is required. Check PipeWire/PipeWire-Pulse sockets, WirePlumber and portal activation rather than enabling every user service.
- The Arch FileChooser preference is `termfilechooser` (other interfaces prefer `hyprland;gtk`). `cmd=filechooser-wrapper.sh` with `TERMCMD=kitty` delegates open/upload to the **packaged Yazi wrapper**. Only Save As invokes Zenity with `GDK_DEBUG=no-portals GTK_USE_PORTAL=0`, scoped to that process to prevent recursion. `create_help_file=0` suppresses the backend’s destination help file. A directory’s MIME handler and the Super+E Yazi shortcut do not test the portal.
- Fcitx5 has US keyboard and Mozc in the profile. Ctrl+Space is the English/Hiragana toggle; do not force GTK/Qt overrides globally on a working native Wayland session. Keep Ctrl+Shift+Space katakana conversion as an open issue.
- With passwordless greetd autologin there is no typed login password to unlock the encrypted **Login** keyring. On a new account, create/select it in Seahorse if needed, unlock it manually and enroll Nextcloud once. The GNOME Keyring socket/daemon provides Secret Service; Seahorse need not autostart. On the reference machine **Nextcloud authentication survived a full reboot** with manual keyring unlock. Preserve existing accounts/sync folders; never put credentials in the repo or use an empty keyring password.

### Brave downloads and Yazi navigation

In the Brave profile, open `brave://settings/downloads`, set **Location** to the user's `~/Downloads`, and turn off **Ask where to save each file before downloading**. Clicking an ordinary download should now save there without a prompt. Explicit **Save link as…** or **Save As…** still opens graphical Zenity; an upload field still opens Yazi. Leave the portal and wrapper settings above in place.

In Yazi, press `g` followed by the second key. The [keymap](../.config/yazi/keymap.toml) maps `gs` → `~/Pictures/Screenshots`, `gr` → `~/code/reports`, `gc` → `~/code`, and `gC` (capital **C**) → `~/.config`.

The [folder rule](../.config/yazi/plugins/folder-rules.yazi/main.lua) sorts `~/Pictures/Screenshots`, `~/Downloads`, `~/code/reports` and their subdirectories by last modification time, newest first, with files and directories mixed. Elsewhere, directories come first and names sort naturally (`file2` before `file10`). In either order, [Yazi’s `mtime` line mode](../.config/yazi/yazi.toml) shows the last modification timestamp beside each entry by default.

### Wireless Android screenshots

1. On an Android 11+ phone, enable **Developer options → Wireless debugging**. Put the phone and workstation on the same Wi-Fi. Arch supplies `adb` in `android-tools` (development profile) and `wl-copy` in `wl-clipboard` (desktop profile).
2. On the phone, choose **Pair device with pairing code**. Run `adb pair PHONE_IP:PAIRING_PORT` using the address and port in that dialog; enter the displayed code at the prompt.
3. Return to the main **Wireless debugging** screen. If `adb devices -l` does not already show the phone as `device`, run `adb connect PHONE_IP:CONNECTION_PORT` using **IP address & port** from this screen. The connection port is distinct from the pairing port. Confirm with `adb devices -l`.
4. After a reboot, Wi-Fi change or disconnect, re-enable Wireless debugging if needed and check `adb devices -l` again. If it did not reconnect automatically, use `adb connect` with the **current** IP and connection port. Repeat pairing only if the workstation is no longer paired.

With the phone as the only connected ADB target, press **Super+Shift+P** in Hyprland. The binding runs `adb exec-out screencap -p | wl-copy`; paste the phone's PNG into an application that accepts images. It does not create a file in `~/Pictures/Screenshots`. If multiple devices or emulators are connected, select the intended one explicitly for a manual capture: `adb -s SERIAL exec-out screencap -p | wl-copy`.

### DPMS wake and TTY recovery

Keep `mouse_move_enables_dpms = true` and `key_press_enables_dpms = true` in the Arch Lua `misc` settings. **Super+Shift+M** switches the displays off; moving the mouse or pressing a key wakes them. The user verified this and all three idle stages on the reference workstation: lock at 10 minutes, displays off at 15, and suspend at 30 with successful resume.

If the displays stay dark, switch to a spare TTY (for example **Ctrl+Alt+F3**) and log in as the same user. Run `hyprctl instances` first and identify the graphical session by its PID or Wayland socket. **Only if its index is `0`**, run the following; otherwise replace `0` with the verified index:

```bash
hyprctl -i 0 dispatch 'hl.dsp.dpms({ action = "enable" })'
```

Return to the graphical VT (VT 1 on the reference setup). Waking a display does not unlock Hyprlock.

### Restore the development workspaces

Keep the existing [workspace launcher](../tmux/workspaces) and adjacent [project definitions](../tmux/workspaces.conf). Restore Git/SSH access and the configured project repositories and worktrees first: a missing directory falls back to `$HOME`, where an OpenCode window could otherwise start. Restore tmux, Zsh, official `opencode`, workmux, and the existing OpenCode status hooks (`workmux setup --hooks` on a fresh development account).

The installer does not put `tmux/workspaces` on PATH. Include `~/code/dotfiles/tmux` in the development login shell's PATH (for the current shell: `export PATH="$HOME/code/dotfiles/tmux:$PATH"`). Check `command -v workspaces tmux zsh opencode workmux` before launching. `workspaces open langlife`, for example, selects that configured project; inside tmux, **Ctrl+A**, then **s** opens the session chooser. Keep the configured OpenCode windows and the workmux status sidebar, which starts on client attach and shows windows from all sessions, grouped by session. Automatic desktop invocation is a separate decision.

**MySQL is required for LangLife development and recovery. Do not substitute SQLite.** Restore the intended MySQL 8.4 instance and verify `pdo_mysql` in the PHP runtime actually used (host or container). `mariadb-clients` provides client tools, not that server.

## 6. Backups and an isolated restore

Identify the **existing** backup filesystem using step 1. Compare its filesystem UUID with the one required by [`backup-arch-restic.sh`](../bin/backup-arch-restic.sh). On a fresh target, create the mount point and configure the matching `/etc/fstab` entry; this is the reference layout with a placeholder, **not** a device name to copy:

```fstab
UUID=<verified-backup-filesystem-UUID> /mnt/wks-backup ext4 defaults,nofail,x-systemd.device-timeout=10s 0 2
```

After mounting that entry on the rebuild target, `findmnt -rn --mountpoint /mnt/wks-backup -o SOURCE,UUID,FSTYPE` must show the expected UUID and `ext4`. The Arch script makes its own UUID check before writing. Obtain the Restic password from a recovery source accessible **without this home or backup repository**. Privately provision it at the file path expected by the script, readable only by the backup user.

| Job | Schedule and coverage |
|---|---|
| `keepassxc-backup.timer` | 04:15 local, persistent; saves changed vault copies privately, retaining the latest 30. Local copies alone are not a second medium. |
| `arch-restic.timer` | 05:00 local, persistent; backs up selected workstation files, vault-related paths, the checkout, user units and local helpers; the current script also selects Fcitx5 and portal directories when present. Tag: `arch-workstation`. |

**Restore drill (manual, private terminal):** With the verified backup disk mounted, set `RESTIC_REPOSITORY=/mnt/wks-backup/restic` and `RESTIC_PASSWORD_FILE` to the privately provisioned file path; **export** both. Do not initialize a new repository or paste the password into a command. Use `restic snapshots --tag arch-workstation` to choose a dated snapshot ID. Restore a known non-sensitive **regular file** first, into a new private directory, never over the original:

```bash
(
  set -e
  umask 077
  printf 'Snapshot ID: '
  IFS= read -r snapshot
  printf 'Account name in that snapshot: '
  IFS= read -r archived_user
  member="/home/$archived_user/code/dotfiles/README.md"
  target="$(mktemp -d "$HOME/restic-restore-test.XXXXXXXX")"
  restic restore "$snapshot" --target "$target" --include "$member"
  test -s "$target$member"
  printf 'Restored file for comparison: %s\n' "$target$member"
)
```

Compare with a known version from that snapshot date; verify modes and symlink targets separately. Validate a restored vault copy privately. The scheduled Arch job **does not dump MySQL or back up the whole project tree**. The older `workstation-restic*` jobs cover different data, alerts and retention; enabling them on a shared repository can affect other hosts’ snapshots. For project recovery, pair a known SQL dump with its application files, restore into a disposable MySQL 8.4 instance and test the application there. The earlier Fedora file/SQL restore and a recent Arch snapshot are not an Arch restore drill.

**Enable the chosen jobs after recovery.** Check the source paths required by [the vault copy job](../bin/backup-keepassxc.sh) and the Arch Restic job, including a restored vault and its local backup directory. `install.sh` deploys unit files only. Once the mount, credentials and inputs are ready, run `systemctl --user daemon-reload` and `systemctl --user enable --now keepassxc-backup.timer arch-restic.timer` on the target. With lingering off, persistent user timers can catch up when the user manager starts. Check `systemctl --user list-timers --all keepassxc-backup.timer arch-restic.timer` and the service journals after a run. An inactive oneshot between runs is normal. Leave `no-sleep.service` off unless an inhibitor is wanted.

Run `bash scripts/arch-workstation-postinstall.sh --check`, then use the [verification checklist](ARCH_REBUILD_VERIFICATION.md) for the interactive and recovery tests. Record the revision, date and results.
