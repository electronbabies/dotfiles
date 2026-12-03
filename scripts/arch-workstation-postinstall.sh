#!/usr/bin/env bash
# Postinstall checks for the Arch workstation described in docs/ARCH_REBUILD_GUIDE.md.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: arch-workstation-postinstall.sh [--check]
  --check       Read-only verification (default). Exit 1 if required items need review.
  -h, --help    Show usage. Package installation belongs to bin/install-packages-arch.sh.
HELP
}

if (($# > 1)); then
  usage >&2
  exit 2
fi
case "${1:---check}" in
  --check) ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

if [[ "$(. /etc/os-release && printf '%s' "${ID:-}")" != arch ]] || ! command -v pacman >/dev/null; then
  echo "This checker requires Arch Linux and pacman." >&2
  exit 2
fi

packages=(
  fcitx5 fcitx5-mozc fcitx5-gtk fcitx5-qt fcitx5-configtool
  gnome-keyring libsecret seahorse
  hypridle hyprlock hyprland kitty yazi zenity ksnip nextcloud-client flatpak
  xdg-desktop-portal-termfilechooser-hunkyburrito-git brave-bin opencode keepassxc restic
)

repo="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
user_flatpak="${FLATPAK_USER_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/flatpak}"
review=0

check() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf 'OK      %s\n' "$label"
  else
    printf 'REVIEW  %s\n' "$label"
    review=$((review + 1))
  fi
}

same_contents() {
  [[ -f "$1" && -f "$2" ]] && cmp -s -- "$1" "$2"
}

private_executable() {
  [[ -f "$1" && ! -L "$1" && "$(stat -c '%a' -- "$1")" == 700 ]]
}

printf '\n=== Selected dependencies for the full Arch workstation ===\n'
for pkg in "${packages[@]}"; do
  check "Installed package: $pkg" pacman -Q "$pkg"
done
# Even `flatpak info --user` initializes a repository in an empty home.
for app in org.signal.Signal com.slack.Slack md.obsidian.Obsidian com.spotify.Client; do
  check "Active user Flatpak: $app" test -f "$user_flatpak/app/$app/current/active/metadata"
done

printf '\n=== Deployed configuration and helpers ===\n'
for file in hypr/hyprland.lua hypr/hypridle.conf hypr/hyprlock.conf yazi/keymap.toml \
  xdg-desktop-portal/hyprland-portals.conf xdg-desktop-portal-termfilechooser/config \
  xdg-desktop-portal-termfilechooser/filechooser-wrapper.sh; do
  check "$file matches this checkout" same_contents "$repo/.config/$file" "$config/$file"
done
lua="$config/hypr/hyprland.lua"
check "Arch Lua sets cm_auto_hdr to 0" grep -Eq '^[[:space:]]*cm_auto_hdr[[:space:]]*=[[:space:]]*0([[:space:],}]|$)' "$lua"
for option in mouse_move_enables_dpms key_press_enables_dpms; do
  check "Arch Lua sets $option to true" grep -Eq "^[[:space:]]*$option[[:space:]]*=[[:space:]]*true[[:space:]]*,?[[:space:]]*(--.*)?$" "$lua"
done
for app in org.signal.Signal com.slack.Slack; do
  check "Lua launch command for $app" grep -Eq "^[[:space:]]*hl\.exec_cmd\(\"flatpak run ${app//./[.]}\"\)" "$lua"
done
check "Executable chooser wrapper" test -x "$config/xdg-desktop-portal-termfilechooser/filechooser-wrapper.sh"
check "Packaged Yazi wrapper" test -x /usr/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
check "Executable F19 screenshot helper" test -x "$HOME/.local/bin/screenshot"
check "F19 helper matches this checkout" same_contents "$repo/bin/screenshot" "$HOME/.local/bin/screenshot"
check "US keyboard in Fcitx5 profile" grep -Fxq 'Name=keyboard-us' "$config/fcitx5/profile"
check "Mozc in Fcitx5 profile" grep -Fxq 'Name=mozc' "$config/fcitx5/profile"
check "Zsh bell disabled" grep -Eq '^[[:space:]]*unsetopt[[:space:]]+beep([[:space:]]|$)' "$HOME/.zshrc"
check "Powerlevel10k .p10k.zsh matches this checkout" same_contents "$repo/.p10k.zsh" "$HOME/.p10k.zsh"
check "Global OpenCode AGENTS.md matches this checkout" same_contents "$repo/opencode/AGENTS.md" "$config/opencode/AGENTS.md"

printf '\n=== Deployed backup scripts and units ===\n'
for file in backup-arch-restic.sh backup-keepassxc.sh; do
  target="$HOME/.local/bin/$file"
  check "$file matches this checkout" same_contents "$repo/bin/$file" "$target"
  check "$file is a regular, non-symlink copy with mode 0700" private_executable "$target"
done
for unit in arch-restic.service arch-restic.timer keepassxc-backup.service keepassxc-backup.timer; do
  check "$unit matches this checkout" same_contents "$repo/systemd/user/$unit" "$config/systemd/user/$unit"
done

printf '\n=== Current session (informational) ===\n'
for name in hypridle fcitx5 nextcloud; do
  if pgrep -u "$UID" -x "$name" >/dev/null; then
    printf 'Running: %s\n' "$name"
  else
    printf 'Not observed: %s\n' "$name"
  fi
done
if [[ "$(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus \
  org.freedesktop.DBus NameHasOwner s org.freedesktop.secrets 2>/dev/null)" == 'b true' ]]; then
  echo 'Secret Service has a D-Bus owner (keyring contents not queried).'
else
  echo 'Secret Service owner not observed, or no user bus available.'
fi
systemctl --user list-timers --all --no-pager arch-restic.timer keepassxc-backup.timer 2>/dev/null ||
  echo 'User timer state unavailable.'

printf '\nRequired checks needing review: %d\n' "$review"
echo 'For session placement, lock/unlock, input, chooser, reboot and restore tests: docs/ARCH_REBUILD_VERIFICATION.md'
if ((review > 0)); then exit 1; fi
