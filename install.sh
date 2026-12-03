#!/usr/bin/env bash
# SugaCoded — Arch and Fedora workstation configuration installer.
# Does not install packages, enable services, or restore credentials.

set -Eeuo pipefail
umask 077

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)-$$"

DRY_RUN=false
BACKUPS_MADE=0

usage() {
  echo "Usage: bash install.sh [--dry-run]"
}

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

for arg in "$@"; do
  case "$arg" in
  --dry-run | --plan) DRY_RUN=true ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    usage
    die "Unknown argument: $arg"
    ;;
  esac
done

((EUID != 0)) || die "Run as your normal user, not root."

DISTRO="$(
  . /etc/os-release
  printf '%s' "$ID"
)"

case "$DISTRO" in
arch | fedora) ;;
*) die "Unsupported distribution: $DISTRO" ;;
esac

# ============================================================
# DEPLOYMENT MANIFEST
# ============================================================

sources=()
targets=()
modes=()

add_item() {
  sources+=("$1")
  targets+=("$2")
  modes+=("${3:-link}")
}

# Shared application configurations.
for app in kitty nvim waybar rofi dunst yazi; do
  add_item ".config/$app" ".config/$app"
done

# Shell configuration.
for file in .bashrc .zshrc .tmux.conf .p10k.zsh; do
  add_item "$file" "$file"
done

# Manage individual Fcitx5 files, not generated application data.
for file in config profile conf/notifications.conf; do
  add_item ".config/fcitx5/$file" ".config/fcitx5/$file"
done

# OpenCode global instructions and existing helper.
add_item "opencode/AGENTS.md" ".config/opencode/AGENTS.md"
add_item "bin/get_opencode_report" ".local/bin/get_opencode_report"

# Screenshot helper.
add_item "bin/screenshot" ".local/bin/screenshot"

# Shared lock screen theme.
add_item ".config/hypr/hyprlock.conf" ".config/hypr/hyprlock.conf"

# Configuration directories previously managed as whole-directory links.
split_dirs=(
  ".config/hypr"
  ".config/fcitx5"
  ".config/fcitx5/conf"
  ".config/xdg-desktop-portal"
)

# ============================================================
# DISTRIBUTION-SPECIFIC CONFIGURATION
# ============================================================

if [[ "$DISTRO" == arch ]]; then
  add_item ".config/hypr/hyprland.lua" ".config/hypr/hyprland.lua"
  add_item ".config/hypr/hypridle.conf" ".config/hypr/hypridle.conf"

  add_item \
    ".config/xdg-desktop-portal/hyprland-portals.conf" \
    ".config/xdg-desktop-portal/hyprland-portals.conf"

  for file in config filechooser-wrapper.sh; do
    add_item \
      ".config/xdg-desktop-portal-termfilechooser/$file" \
      ".config/xdg-desktop-portal-termfilechooser/$file"
  done

  split_dirs+=(".config/xdg-desktop-portal-termfilechooser")

  # Backup executables are installed with restricted permissions.
  for file in backup-arch-restic.sh backup-keepassxc.sh; do
    add_item "bin/$file" ".local/bin/$file" 0700
  done

  # Deploy units without enabling them.
  for unit in \
    arch-restic.service \
    arch-restic.timer \
    keepassxc-backup.service \
    keepassxc-backup.timer \
    no-sleep.service; do

    add_item "systemd/user/$unit" ".config/systemd/user/$unit"
  done

else
  add_item ".config/hypr/hyprland.conf" ".config/hypr/hyprland.conf"

  add_item \
    ".config/hypr/hypridle-fedora.conf" \
    ".config/hypr/hypridle.conf"

  add_item \
    ".config/xdg-desktop-portal/hyprland-portals-fedora.conf" \
    ".config/xdg-desktop-portal/hyprland-portals.conf"
fi

# ============================================================
# PREFLIGHT
# ============================================================

printf 'Distribution: %s\n' "$DISTRO"
printf 'Repository:   %s\n' "$DOTFILES_DIR"
printf 'Target home:  %s\n\n' "$HOME"

errors=0

for i in "${!sources[@]}"; do
  source="$DOTFILES_DIR/${sources[$i]}"

  if [[ ! -e "$source" ]]; then
    printf 'Missing required source: %s\n' "$source" >&2
    errors=$((errors + 1))
  elif [[ "${modes[$i]}" != link && ! -f "$source" ]]; then
    printf 'Expected regular file: %s\n' "$source" >&2
    errors=$((errors + 1))
  fi
done

for executable in bin/screenshot bin/get_opencode_report; do
  if [[ ! -x "$DOTFILES_DIR/$executable" ]]; then
    printf 'Not executable: %s\n' "$executable" >&2
    errors=$((errors + 1))
  fi
done

if [[ "$DISTRO" == arch ]]; then
  wrapper="$DOTFILES_DIR/.config/xdg-desktop-portal-termfilechooser/filechooser-wrapper.sh"

  if [[ ! -x "$wrapper" ]]; then
    echo "File chooser wrapper is not executable." >&2
    errors=$((errors + 1))
  fi
fi

# Only migrate directory links that point to our own repository.
# Unexpected directory links require manual review.
for relative in "${split_dirs[@]}"; do
  target="$HOME/$relative"
  expected="$DOTFILES_DIR/$relative"

  if [[ -L "$target" ]]; then
    if [[ "$(realpath -m -- "$target")" != "$(realpath -m -- "$expected")" ]]; then
      printf 'Unexpected directory symlink: %s\n' "$target" >&2
      errors=$((errors + 1))
    fi
  elif [[ -e "$target" && ! -d "$target" ]]; then
    printf 'Expected directory: %s\n' "$target" >&2
    errors=$((errors + 1))
  fi
done

((errors == 0)) || die "Preflight failed. Nothing changed."

echo "Required configuration sources verified."

# ============================================================
# DRY RUN
# ============================================================

if $DRY_RUN; then
  printf '\n=== Deployment plan ===\n'

  for relative in "${split_dirs[@]}"; do
    if [[ -L "$HOME/$relative" ]]; then
      printf 'Convert directory link to individual files: %s\n' \
        "$HOME/$relative"
    fi
  done

  for i in "${!sources[@]}"; do
    printf '[%s] %s -> %s\n' \
      "${modes[$i]}" \
      "${sources[$i]}" \
      "$HOME/${targets[$i]}"
  done

  printf '\nDry run complete. Nothing changed.\n'
  exit 0
fi

# ============================================================
# BACKUP AND DEPLOYMENT HELPERS
# ============================================================

LAST_BACKUP=""

backup_target() {
  local target="$1"
  local relative backup

  LAST_BACKUP=""

  if [[ ! -e "$target" && ! -L "$target" ]]; then
    return 0
  fi

  relative="${target#"$HOME"/}"
  backup="$BACKUP_DIR/$relative"

  mkdir -p -- "$(dirname -- "$backup")"
  mv -T -- "$target" "$backup"

  LAST_BACKUP="$backup"
  BACKUPS_MADE=1

  printf 'Backed up: %s -> %s\n' "$target" "$backup"
}

# Convert a previously linked configuration directory into a
# real directory without modifying its repository contents.
split_directory() {
  local target="$HOME/$1"

  if [[ ! -L "$target" ]]; then
    return 0
  fi

  backup_target "$target"

  if ! mkdir -p -- "$target"; then
    mv -T -- "$LAST_BACKUP" "$target"
    die "Unable to create configuration directory: $target"
  fi

  printf 'Converted directory link: %s\n' "$target"
}

deploy_item() {
  local source="$DOTFILES_DIR/$1"
  local target="$HOME/$2"
  local mode="$3"
  local parent resolved_parent staging

  # Preserve already-correct links.
  if [[ "$mode" == link && -L "$target" ]]; then
    if [[ "$(realpath -m -- "$target")" == "$(realpath -m -- "$source")" ]]; then
      printf 'Already linked: %s\n' "$target"
      return 0
    fi
  fi

  # Preserve identical installed copies with correct permissions.
  if [[ "$mode" != link && -f "$target" && ! -L "$target" ]]; then
    if cmp -s "$source" "$target" &&
      [[ "$(stat -c '%a' "$target")" == "${mode#0}" ]]; then
      printf 'Already installed: %s\n' "$target"
      return 0
    fi
  fi

  parent="$(dirname -- "$target")"
  resolved_parent="$(realpath -m -- "$parent")"

  # Never accidentally write into the repository through a
  # previously linked parent configuration directory.
  case "$resolved_parent" in
  "$DOTFILES_DIR" | "$DOTFILES_DIR/"*)
    die "Target parent resolves inside repository: $parent"
    ;;
  esac

  mkdir -p -- "$parent"

  # Prepare the replacement before displacing the existing target.
  staging="$(mktemp -d "$parent/.dotfiles-stage.XXXXXXXX")"

  if [[ "$mode" == link ]]; then
    if ! ln -s -- "$source" "$staging/item"; then
      rmdir -- "$staging"
      die "Unable to prepare link: $target"
    fi
  else
    if ! install -m "$mode" -- "$source" "$staging/item"; then
      rm -f -- "$staging/item"
      rmdir -- "$staging"
      die "Unable to prepare file: $target"
    fi
  fi

  backup_target "$target"

  if ! mv -T -- "$staging/item" "$target"; then
    if [[ -n "$LAST_BACKUP" && ! -e "$target" && ! -L "$target" ]]; then
      mv -T -- "$LAST_BACKUP" "$target"
    fi

    rm -f -- "$staging/item"
    rmdir -- "$staging"

    die "Unable to deploy: $target"
  fi

  rmdir -- "$staging"

  printf 'Deployed: %s\n' "$target"
}

# ============================================================
# APPLY CONFIGURATION
# ============================================================

for relative in "${split_dirs[@]}"; do
  split_directory "$relative"
done

for i in "${!sources[@]}"; do
  deploy_item \
    "${sources[$i]}" \
    "${targets[$i]}" \
    "${modes[$i]}"
done

# ============================================================
# SUMMARY
# ============================================================

printf '\nConfiguration deployment complete.\n'

if ((BACKUPS_MADE)); then
  printf 'Previous targets saved under: %s\n' "$BACKUP_DIR"
else
  printf 'No existing targets needed backup.\n'
fi

printf '\n'
echo "No packages installed."
echo "No services enabled or restarted."
echo "No credentials restored."
echo "No disk or mount configuration changed."
echo "Review the deployed configuration before restarting your desktop."
