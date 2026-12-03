#!/usr/bin/env bash
# SugaCoded / Fedora — packages only, not dotfiles or service activation.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: bash install-packages-fedora.sh [desktop|development|flatpaks|all] [--dry-run] [--yazi-copr] [--brave-native]

  desktop        Fedora workstation tools, KeePassXC, Restic, Hyprland dependencies (default)
  development    PHP/Laravel, JS, Podman, Android platform tools, build tools
  flatpaks       Obsidian, Signal, Slack, Spotify (NOT Steam or Brave)
  all            All three groups
  --dry-run      Show the package sets; no changes
  --yazi-copr    Enable the documented third-party Yazi COPR (explicit opt-in)
  --brave-native Add Brave official RPM repository and install native Brave (opt-in)

No service enablement or dotfiles changes. Review COPR and vendor repo trust first.
HELP
}
profile=desktop
dry_run=false
yazi_copr=false
brave_native=false
for arg in "$@"; do
  case "$arg" in
  desktop | development | flatpaks | all) profile="$arg" ;;
  --dry-run | --plan) dry_run=true ;;
  --yazi-copr) yazi_copr=true ;;
  --brave-native) brave_native=true ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    printf 'Unknown argument: %s\n' "$arg" >&2
    usage >&2
    exit 2
    ;;
  esac
done

desktop=(
  hyprland xorg-x11-server-Xwayland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  polkit NetworkManager network-manager-applet
  waybar rofi wofi dolphin dunst hypridle hyprlock kanshi cliphist swaybg
  grim slurp ksnip wl-clipboard playerctl brightnessctl pavucontrol
  pipewire wireplumber
  fcitx5 fcitx5-mozc fcitx5-configtool fcitx5-gtk fcitx5-qt
  google-noto-sans-fonts google-noto-sans-cjk-fonts google-noto-emoji-fonts
  kitty zsh tmux neovim git openssh-clients sudo curl wget unzip zip rsync
  btop fastfetch fd-find ripgrep fzf bat eza tree jq zoxide
  keepassxc restic nextcloud-client flatpak gnome-keyring seahorse
)
development=(
  gcc gcc-c++ make cmake git-lfs gh podman fuse-overlayfs slirp4netns
  php-cli php-mysqlnd php-intl php-mbstring composer
  nodejs npm python3 python3-pip
  java-latest-openjdk-devel android-tools
)
flatpak_apps=(md.obsidian.Obsidian org.signal.Signal com.slack.Slack com.spotify.Client)

print_list() {
  local label="$1"
  shift
  printf '\n%s (%s entries):\n' "$label" "$#"
  printf '  %s\n' "$@"
}
if $dry_run; then
  [[ "$profile" == desktop || "$profile" == all ]] && print_list 'Fedora desktop RPMs' "${desktop[@]}"
  [[ "$profile" == development || "$profile" == all ]] && print_list 'Fedora development RPMs' "${development[@]}"
  [[ "$profile" == flatpaks || "$profile" == all ]] && print_list 'Flatpak app IDs' "${flatpak_apps[@]}"
  $yazi_copr && echo 'Opt-in: enable lihaohong/yazi COPR + install Yazi'
  $brave_native && echo 'Opt-in: add Brave official RPM repo + install Brave'
  exit 0
fi

if [[ "$(
  . /etc/os-release
  echo "$ID"
)" != fedora ]]; then
  echo 'ERROR: This installer must be run on Fedora Linux.' >&2
  exit 1
fi

if [[ "$profile" == desktop || "$profile" == all ]]; then
  # Do not upgrade the whole system or replace COPR Hyprland packages implicitly.
  sudo dnf install "${desktop[@]}"
fi
if [[ "$profile" == development || "$profile" == all ]]; then
  sudo dnf install "${development[@]}"
fi
if [[ "$profile" == flatpaks || "$profile" == all ]]; then
  if ! command -v flatpak >/dev/null 2>&1; then sudo dnf install flatpak; fi
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  flatpak install --user flathub "${flatpak_apps[@]}"
fi
if $yazi_copr; then
  if ! command -v dnf >/dev/null 2>&1; then exit 1; fi
  sudo dnf install dnf-plugins-core
  sudo dnf copr enable lihaohong/yazi
  sudo dnf install yazi
fi
if $brave_native; then
  sudo dnf install dnf-plugins-core
  sudo dnf config-manager addrepo --from-repofile=https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo
  sudo dnf install brave-browser
fi
echo 'Done. Packages installed; services and configuration symlinks unchanged.'
