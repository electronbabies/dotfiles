#!/usr/bin/env bash
# Read-only Fedora package and Flatpak inventory from Arch's mounted Fedora drive.
# Requires Python 3; reads the Fedora RPM SQLite database, not configuration secrets.
set -euo pipefail

if ! command -v python3 >/dev/null 2>&1; then
  echo 'Python 3 required: sudo pacman -S --needed python' >&2
  exit 1
fi
if [[ "$(. /etc/os-release; echo "$ID")" != arch ]]; then
  echo 'This script is intended to run on Arch against the offline Fedora filesystem.' >&2
  exit 1
fi

FEDORA_ROOT=/mnt/fedora-root
FEDORA_HOME=/mnt/fedora-home
FEDORA_BTRFS_PARTUUID=290c9aed-f3f6-4848-92ea-9234b4d420e6
PART="/dev/disk/by-partuuid/$FEDORA_BTRFS_PARTUUID"

if ! mountpoint -q "$FEDORA_ROOT"; then
  [[ -b "$PART" ]] || { echo 'Fedora Btrfs partition not found by PARTUUID.' >&2; exit 1; }
  sudo mkdir -p "$FEDORA_ROOT"
  sudo mount -o ro,subvol=root "$PART" "$FEDORA_ROOT"
fi
if ! mountpoint -q "$FEDORA_HOME"; then
  [[ -b "$PART" ]] || { echo 'Fedora Btrfs partition not found by PARTUUID.' >&2; exit 1; }
  sudo mkdir -p "$FEDORA_HOME"
  sudo mount -o ro,subvol=home "$PART" "$FEDORA_HOME"
fi

OUT="$HOME/fedora-package-inventory-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
export FEDORA_ROOT FEDORA_HOME OUT
python3 - <<'PY'
from pathlib import Path
import os, sqlite3

root=Path(os.environ['FEDORA_ROOT']); home=Path(os.environ['FEDORA_HOME'])
out=Path(os.environ['OUT'])
# Fedora RPM database normally lives here; old path is retained for portability.
locations=[root/'usr/lib/sysimage/rpm/rpmdb.sqlite',root/'var/lib/rpm/rpmdb.sqlite']
db=next((p for p in locations if p.is_file()),None)
if not db:
    raise SystemExit('No readable Fedora RPM SQLite database found; no inventory generated.')
# immutable mode is read-only and avoids changing SQLite WAL or lock files.
connection=sqlite3.connect(f'file:{db}?immutable=1',uri=True)
try:
    rows=connection.execute('SELECT DISTINCT key FROM Name ORDER BY key').fetchall()
finally:
    connection.close()
packages=sorted({str(v[0]) for v in rows if v[0]})
(out/'fedora-rpm-installed.txt').write_text('\n'.join(packages)+'\n')

user=home/'electronbabies'
for name, directory in [
    ('fedora-flatpak-user.txt',user/'.local/share/flatpak/app'),
    ('fedora-flatpak-system.txt',root/'var/lib/flatpak/app'),
]:
    ids=sorted(p.name for p in directory.iterdir() if p.is_dir()) if directory.is_dir() else []
    (out/name).write_text('\n'.join(ids)+('\n' if ids else ''))

# Useful executable names for things manually installed outside DNF/Flatpak.
for name,directory in [('usr-local-bin.txt',root/'usr/local/bin'),
                       ('user-local-bin.txt',user/'.local/bin')]:
    entries=sorted(p.name for p in directory.iterdir()) if directory.is_dir() else []
    (out/name).write_text('\n'.join(entries)+('\n' if entries else ''))

watched=['keepassxc','restic','yazi','hyprland','waybar','rofi','dunst','hypridle',
         'kanshi','cliphist','swaybg','neovim','kitty','tmux','zsh',
         'nextcloud-client','podman','fcitx5-mozc','android-tools',
         'php-cli','composer','nodejs','flatpak']
present=set(packages)
with (out/'important-packages.txt').open('w') as f:
    for name in watched:
        f.write(f'{"PRESENT" if name in present else "NOT IN RPMDB"}\t{name}\n')

print('Fedora RPM packages indexed:',len(packages))
print('Output folder:',out)
print('IMPORTANT: Inventory lists all RPMs, including dependencies; it does not')
print('identify what you explicitly installed or what third-party installers managed.')
print('Review output for private application names before sharing.')
PY
