#!/usr/bin/env bash
set -euo pipefail
umask 077

SOURCE="$HOME/Nextcloud/Private/Passwords/Passwords.kdbx"
BACKUP_DIR="$HOME/.local/share/password-vault/backups"
KEEP=30

mkdir -p "$BACKUP_DIR"

if [[ ! -s "$SOURCE" ]]; then
    echo "ERROR: KeePassXC database missing or empty."
    exit 1
fi

shopt -s nullglob
backups=("$BACKUP_DIR"/Passwords-daily-*.kdbx)

# Skip backups when the database hasn't changed.
if (( ${#backups[@]} > 0 )); then
    latest="${backups[${#backups[@]}-1]}"

    if cmp -s "$SOURCE" "$latest"; then
        echo "Database unchanged. Skipping."
        exit 0
    fi
fi

timestamp=$(date +%Y-%m-%d_%H-%M-%S)
destination="$BACKUP_DIR/Passwords-daily-$timestamp.kdbx"

# Copy to a temporary file, then rename atomically.
temp=$(mktemp "$BACKUP_DIR/.Passwords-daily.XXXXXXXX")
trap 'rm -f -- "$temp"' EXIT

cp "$SOURCE" "$temp"
chmod 600 "$temp"
mv "$temp" "$destination"

# Retain only the latest 30 automatic backups.
backups=("$BACKUP_DIR"/Passwords-daily-*.kdbx)

if (( ${#backups[@]} > KEEP )); then
    remove_count=$((${#backups[@]} - KEEP))

    for ((i=0; i<remove_count; i++)); do
        rm -- "${backups[i]}"
    done
fi

echo "Backup created: $destination"
