#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

MOUNT="/mnt/wks-backup"
UUID="bc9ad254-b3b2-4a25-9159-06cd38d1f0c4"

[[ "$(findmnt -rn -o UUID --mountpoint "$MOUNT")" == "$UUID" ]] || {
  echo "ERROR: Correct backup drive isn't mounted."
  exit 1
}

export RESTIC_REPOSITORY="$MOUNT/restic"
export RESTIC_PASSWORD_FILE="$HOME/.local/share/backup-secrets/restic-password"

[[ -r "$RESTIC_PASSWORD_FILE" ]] || exit 1

mkdir -p "$HOME/.cache"
exec 9>"$HOME/.cache/workstation-restic.lock"
flock -w 600 9

paths=(
  "$HOME/code/dotfiles"
  "$HOME/.config/systemd/user"
  "$HOME/.local/bin"
  "$HOME/.local/share/password-vault/backups"
  "$HOME/Nextcloud/Private/Passwords"
  "$HOME/.zshrc"
  "$HOME/.tmux.conf"
)

for path in "${paths[@]}"; do
  [[ -e "$path" ]] || {
    echo "ERROR: Missing $path"
    exit 1
  }
done

for path in \
  "$HOME/.ssh" \
  "$HOME/.gitconfig" \
  "$HOME/.config/hypr" \
  "$HOME/.config/kitty" \
  "$HOME/.config/nvim" \
  "$HOME/.config/rofi" \
  "$HOME/.config/waybar" \
  "$HOME/.config/dunst" \
  "$HOME/.config/fcitx5" \
  "$HOME/.config/xdg-desktop-portal" \
  "$HOME/.config/xdg-desktop-portal-termfilechooser" \
  "$HOME/.config/yazi"; do
  [[ -e "$path" ]] && paths+=("$path")
done

restic backup --tag arch-workstation "${paths[@]}"
