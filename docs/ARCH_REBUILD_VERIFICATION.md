# Arch rebuild verification

Use this after the [Arch rebuild guide](ARCH_REBUILD_GUIDE.md). Record **revision, working-tree changes, host, date and result** for each rebuild. A test on the original XPS is evidence about that machine only.

## Evidence as of 2026-12-03

The postinstall checker reported zero items needing review on the reference machine. In an empty disposable home it reported missing items, exited 1, and left the home empty.

| Area | Evidence on the reference workstation | What is still open |
|---|---|---|
| Graphics and startup | User verified the fullscreen-delay fix (`render.cm_auto_hdr = 0`) and Signal/Slack autostart after reboot. Audit observed three 1440p outputs, Brave on 3, both messengers on 5, Kitty on 6, and Hypridle running directly. | Recheck connectors, refresh rates, workspace placement and keyboard behavior on the rebuild. |
| Input and accounts | Ctrl+Space English/Hiragana in Brave and Nextcloud authentication persistence across reboot were user-verified. The encrypted keyring is manually unlocked on autologin; Secret Service has a bus owner. | Cross-toolkit IME, Ctrl+Shift+Space full-width katakana, and first-time keyring enrollment on a clean home. |
| Lock and power | **User-verified December 3:** manual Hyprlock lock and password authentication; automatic **10-minute lock**, **15-minute monitor shutdown (DPMS)** and **30-minute suspend with successful resume**. Manual DPMS shutdown and wake also worked after enabling both `mouse_move_enables_dpms` and `key_press_enables_dpms`. | All scheduled power stages passed on the reference workstation. Repeat them on each new installation. |
| Browser and Yazi | **User-verified December 3:** Yazi browser uploads, graphical Zenity Save As, an actual ZIP download, and all four Yazi directory shortcuts (`gs`, `gr`, `gc`, `gC`). | Full chooser edge cases, including multi-select, directory uploads, cancellation, overwrite and unusual filenames. |
| Scratch terminal and clipboard | **User-verified December 3:** Super+grave launched the scratch terminal. Both clipboard watchers are configured with `--max-items 500`. | Scratch terminal hide/restore and clipboard retention after a fresh login. |
| Backups | Both daily timers were enabled/active; the original audit recorded an Arch snapshot saved at 05:00 JST. The new checkout includes their scripts and units. | Cold restoration using independent credentials; file/SQL recovery together. The separate maintenance and broader workstation timers were disabled. |
| Deployment | **User-verified December 3 in a disposable home:** the installer migrated the legacy Hyprland directory symlink, preserved an unmanaged Fcitx5 file in place, and kept the original `.zshrc` in its backup. Earlier isolated runs preserved a chooser sibling, made regular `0700` backup-script copies, restored a displaced `.bashrc`, and left the second deployment unchanged. | A complete rebuild from a clean revision and independent recovery remain unverified. |
| Fedora | The Fedora package plan printed successfully. The manifest selects separate compositor, idle and portal settings. | RPM transactions, Flatpak scope and a booted Fedora session. |

## Read-only checks

From the **complete reviewed checkout**, in the regular user’s session:

```bash
bash scripts/arch-workstation-postinstall.sh --check
hyprctl configerrors
hyprctl getoption render:cm_auto_hdr
hyprctl getoption misc:mouse_move_enables_dpms
hyprctl getoption misc:key_press_enables_dpms
hyprctl monitors
hyprctl workspaces
systemctl is-enabled NetworkManager.service greetd.service
systemctl --user is-active gnome-keyring-daemon.socket pipewire.socket pipewire-pulse.socket wireplumber.service
systemctl --user list-timers --all keepassxc-backup.timer arch-restic.timer
pacman -Qo /usr/bin/opencode
```

You can run the checker from a TTY. `--check` (the default) exits **0** when its selected package, Flatpak, helper and config checks match the full reference profile, **1** when an item needs review, **2** for usage/unsupported host. A personal config difference or desktop-only install can legitimately produce `REVIEW`. It inspects existing per-user Flatpak deployment metadata without initializing a repository. It uses the active XDG config path; the installer targets `~/.config`. Lua launch declarations and file matches do not prove the session actually launched an app. Process, D-Bus and timer observations are informational. No keyring contents, backup credentials, or clipboard entries are queried.

The checker compares the deployed Yazi keymap, Powerlevel10k configuration, global OpenCode `AGENTS.md`, and both backup scripts and all four service/timer files with the checkout. It also checks both DPMS wake settings in the deployed Lua and requires the backup executables to be regular, non-symlink copies with mode `0700`. For package installation use only the [Arch package installer](../bin/install-packages-arch.sh).

## Acceptance on a fresh target

- [ ] **Checkout and rerun:** From a clean revision or identified complete working copy, confirm all required sources and the safe dry-run branch first. In a disposable home test empty targets, correct links, a legacy Hyprland directory symlink, and unrelated chooser/Fcitx5 files. Compare links, contents, permissions and backups after two deployments. Restore an original `.zshrc` using its recorded backup path. Verify both backup executables are ordinary files with mode `0700`.
- [ ] **Login, graphics and audio:** Boot from the Arch ESP, unlock the root volume and reach the configured greetd session. Check networking, audio output/input and the fallback greeter. Expect HDMI-A-2 / DP-1 / DP-4 left-to-right at about 100 / 165 / 100 Hz on the XPS. Try Super+F fullscreen without the previous delay.
- [ ] **Workspaces and launches:** Confirm F13–F18 select 5, 6, 3, 4, 1, 2; Shift+same moves the window. Super+1…0 selects 1…10. Verify startup placement after an actual login, Super+grave scratch terminal launch/hide/restore, Super+E Yazi, Super+O vault notes, Super+S Spotify and Super+G native Brave Gmail. Super+Shift+M powers down displays; it is not a lock.
- [ ] **Portals:** Check that an ordinary Brave download lands in `~/Downloads` without prompting. In Brave and a sandboxed app that uses the portal, try single/multiple file selection, directory upload and cancel. Explicit Save As should give exactly one Zenity dialog; test suggested names, spaces, Japanese text, overwrite and cancellation with disposable files. Verify no help file is created, and that screen sharing still uses the Hyprland backend.
- [ ] **Input and keyring:** Type and convert Japanese with Ctrl+Space in Brave, Kitty/Neovim, GTK and Qt; record katakana separately. After a full reboot manually unlock the encrypted Login keyring as needed, confirm Nextcloud resumes sync without browser reauthorization, and leave the existing account and synced files intact.
- [ ] **Lock, idle and resume:** With [TTY recovery](ARCH_REBUILD_GUIDE.md#dpms-wake-and-tty-recovery) available, verify manual lock/password unlock and wake from manual DPMS-off with mouse movement and a keypress. Without an idle inhibitor, observe the 10-minute lock, 15-minute monitor shutdown and 30-minute suspend. Require authentication on return; check all displays and workspace placement after resume.
- [ ] **Daily tools:** F19 selects an area with slurp/grim and opens ksnip; F20/F21 copy focused/all outputs; F22/F23 save the focused/all outputs respectively under `~/Pictures/Screenshots`. Pair and reconnect a [wireless Android device](ARCH_REBUILD_GUIDE.md#wireless-android-screenshots) and paste a Super+Shift+P capture. Check Super+V retention after fresh login with harmless samples, terminal/tmux/Neovim copy-paste and Yazi `g s` (screenshots), `g r` (reports), `g c` (code) and `g C` (config). Test Neovim’s first-launch builds and the packaged OpenCode binary.
- [ ] **Recovery and development:** Verify the backup disk identity, schedule, actual snapshot, local vault copy and [isolated restore](ARCH_REBUILD_GUIDE.md#6-backups-and-an-isolated-restore). Check how a failed job is noticed. Restore project directories before workspace automation; validate PHP/MySQL connectivity and matching SQL/application-file recovery without touching production or the fallback.
- [ ] **Fedora fallback:** On a separately chosen Fedora boot or test system, check RPM resolution, user/system Flatpak scope, native Brave, legacy idle dispatcher, lock, GTK file chooser and keybinding conflicts. Preserve the fallback drive throughout the Arch rebuild.
