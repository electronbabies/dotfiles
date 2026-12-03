# Fedora and Arch workstation software inventory

**2026-12-03.** The package scripts are the manifests for a **new install**. The saved Fedora inventory describes an **existing fallback**; its 2,422 RPM names include dependencies. Do not replay that list as a package transaction. For the supported Arch starting point and installation order, use the [Arch rebuild guide](ARCH_REBUILD_GUIDE.md).

## Package sources

| Workflow | Arch | Fedora fallback |
|---|---|---|
| Hyprland, idle and lock | `hyprland`, `hypridle`, `hyprlock`; Lua compositor config | Same package names in the RPM profile; legacy `.conf`, DPMS dispatch and Kanshi resume. Verify against the installed compositor version. |
| Files and screenshots | Official `yazi`, `kitty`, `zenity`, `grim`, `slurp`, `ksnip`; AUR `xdg-desktop-portal-termfilechooser-hunkyburrito-git` | GTK FileChooser; Yazi via `lihaohong/yazi` COPR (opt-in). The RPM profile also includes Dolphin, Wofi and ksnip for the legacy bindings. |
| Browser | **Native `brave-bin`**, AUR `--brave`; Arch Gmail shortcut runs `brave` | Saved RPM inventory records **native `brave-browser`**. `--brave-native` selects the official vendor RPM repo. Flatpak Brave in early migration notes is historical. |
| Messenger, music and notes apps | User Flathub: `org.signal.Signal`, `com.slack.Slack`, `com.spotify.Client`, `md.obsidian.Obsidian` | Same IDs in the installer, but the saved Fedora inventory records **system** Flatpaks. Check scope before installing. |
| Japanese and keyring | Fcitx5/Mozc, GTK/Qt modules, config tool; GNOME Keyring, libsecret, Seahorse | Corresponding Fcitx5/Mozc and keyring RPMs; verify real GTK/Qt input on Fedora. |
| Vault, sync and recovery | Native `keepassxc`, `nextcloud-client`, `restic`; Arch scripts and timers are a separate deployment step | Previous Fedora cleanup verified daily vault copies, encrypted Restic backups, and a file/SQL restore. Preserve that recovery path. |
| Development | `github-cli`, Podman, PHP/Composer, `mariadb-clients`, JS, Java/Android tools; **`extra/opencode`** | `gh`, Podman, PHP with `php-mysqlnd` and `php-intl`, JS, Java/Android tools. Rootless Podman and a LangLife MySQL 8.4 container worked on the original Fedora installation. No OpenCode entry in the Fedora profile. |

Both distributions also have Kitty, Zsh, tmux, Neovim, Waybar, Dunst, Rofi, `wl-clipboard`, `cliphist` and common CLI tools in their desktop profile. Steam appeared in older Fedora notes but is deliberately excluded from both installers. Android Studio, JetBrains IDEs, workmux, account credentials, projects and databases are separate.

## Preview the manifests

From the root of the complete checkout, as the regular user:

```bash
bash bin/install-packages-arch.sh all --brave --yay --dry-run
bash bin/install-packages-fedora.sh all --yazi-copr --brave-native --dry-run
```

[Arch](../bin/install-packages-arch.sh) and [Fedora](../bin/install-packages-fedora.sh) accept `desktop` (default), `development`, `flatpaks` or `all`. A dry run prints the selected names; it does not resolve them on a mirror or test a session. Configuration belongs to [`install.sh`](../install.sh), not the package profiles.

On Arch the desktop chooser requires an AUR backend even without Brave. If those packages are missing, use a reviewed `paru`/`yay`, or select `--yay` explicitly. The bootstrap gets `git` and `base-devel`, clones the AUR source, and prompts before `makepkg -si` as the regular user. `bash bin/install-packages-arch.sh --yay` alone requests only the helper; `all --brave` is the full package selection. OpenCode does not need an AUR helper.

## Fedora fallback

An Arch rebuild does not require booting, mounting or installing anything on Fedora. On the reference machine Fedora is on the separate 2 TB Predator NVMe; the Seagate is the backup disk. Use the [disk identity checks](ARCH_REBUILD_GUIDE.md#1-identify-the-machine-and-recovery-media), not historical device names.

If deliberately rebuilding a **Fedora target**, boot it first and work there as the regular user:

1. Use `dnf repoquery --userinstalled`, `dnf repolist` and `flatpak list --app --columns=application,installation` to identify existing RPMs, third-party repos, and user versus system apps. Preserve existing Fedora backup jobs and recovery credentials.
2. Preview the Fedora profile above; check package availability for the target release, especially Hyprland, Hyprlock and `network-manager-applet`. On a fresh target use `bash bin/install-packages-fedora.sh desktop`, and `bash bin/install-packages-fedora.sh development` if needed. Add `--yazi-copr` or `--brave-native` only after reviewing the source and checking whether the repo already exists; the Brave option attempts to add it on every invocation.
3. `bash bin/install-packages-fedora.sh flatpaks` installs **per-user**. Skip it when keeping the existing system installations; `all` would also request these user copies.
4. If needed on a fresh home, run `bash bin/install-shell-dependencies.sh` after installing Git and Zsh. Inspect the installer revision as in the [checkout instructions](ARCH_REBUILD_GUIDE.md#2-obtain-the-complete-checkout) before `bash install.sh --dry-run`. On Fedora the plan must select `hyprland.conf`, `hypridle-fedora.conf` as `hypridle.conf`, and `hyprland-portals-fedora.conf` as `hyprland-portals.conf`. Run `bash install.sh` only on the intended target after reviewing the plan.
5. Test the GTK portal, native Brave, Japanese input, lock/unlock, and legacy Super+E / Super+V / mouse bindings there. The Fedora config has duplicate binding declarations; their effective behavior has not been validated in this pass. Arch’s termfilechooser wrapper and backup units are not part of the Fedora manifest.

### Reading the saved offline inventory

When an offline inventory is generated, its output directory is `~/fedora-package-inventory-YYYYMMDD-HHMMSS/`. It contains:

- `fedora-rpm-installed.txt` (all RPM names) and `important-packages.txt` (selected essentials).
- `fedora-flatpak-user.txt` and `fedora-flatpak-system.txt` (application IDs by installation).
- `usr-local-bin.txt` and `user-local-bin.txt` (filenames, not provenance).

The [offline inventory helper](../bin/inventory-fedora-from-arch.sh) uses a fixed PARTUUID, Btrfs subvolumes and Fedora username. Although it opens the RPM SQLite database read-only, it can create mount points, mount the offline disk, leave mounts in place and write a new output directory. It trusts existing mounts without verifying their source/options; `ro` alone does not preclude Btrfs tree-log replay. Use saved results for reference, or run the native queries above on a deliberately booted Fedora system. Neither inventory identifies all AppImages, manual installs or language-managed tools.
