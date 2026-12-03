#!/usr/bin/env bash
# SugaCoded / Arch — packages only, not dotfiles or service activation.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: bash install-packages-arch.sh [desktop|development|flatpaks|all] [--dry-run] [--brave] [--yay]

  desktop       Hyprland, desktop utilities, file chooser, fonts, audio, backups
  development   PHP/Laravel, JS, Podman, Android tools, OpenCode, build tools
  flatpaks      Obsidian, Signal, Slack, Spotify (NOT Steam or Flatpak Brave)
  all           All three groups
  --dry-run     Print requested package sets without installing
  --brave       Install native Brave from the AUR
  --yay         Opt-in: bootstrap yay from AUR (review PKGBUILD before build)

The desktop profile requires the termfilechooser AUR package.

No system services are enabled, and dotfiles are not changed.
AUR helpers are only bootstrapped with the explicit --yay option.
HELP
}

profile=desktop
profile_given=false
dry_run=false
brave=false
yay_bootstrap=false

for arg in "$@"; do
  case "$arg" in
  desktop | development | flatpaks | all)
    profile="$arg"
    profile_given=true
    ;;
  --dry-run | --plan) dry_run=true ;;
  --brave) brave=true ;;
  --yay) yay_bootstrap=true ;;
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

# AUR-only requests should not reinstall the desktop.
if ($brave || $yay_bootstrap) && ! $profile_given; then
  profile=optin
fi

desktop=(
  hyprland xorg-xwayland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  polkit networkmanager network-manager-applet
  waybar rofi dunst hypridle hyprlock kanshi cliphist swaybg
  grim slurp ksnip wl-clipboard playerctl brightnessctl pavucontrol
  pipewire pipewire-pulse wireplumber
  fcitx5 fcitx5-gtk fcitx5-qt fcitx5-mozc fcitx5-configtool
  noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-dejavu
  kitty zsh tmux neovim git openssh sudo curl wget unzip zip rsync
  btop fastfetch fd ripgrep fzf bat eza tree jq zoxide yazi zenity
  keepassxc restic nextcloud-client flatpak gnome-keyring seahorse greetd
)

development=(
  base-devel cmake git-lfs github-cli podman fuse-overlayfs slirp4netns
  php composer mariadb-clients
  nodejs npm pnpm python python-pip
  jdk-openjdk android-tools opencode
)

flatpak_apps=(
  md.obsidian.Obsidian
  org.signal.Signal
  com.slack.Slack
  com.spotify.Client
)

aur_packages=()

if [[ "$profile" == desktop || "$profile" == all ]]; then
  aur_packages+=(xdg-desktop-portal-termfilechooser-hunkyburrito-git)
fi

if $brave; then
  aur_packages+=(brave-bin)
fi

print_list() {
  local label="$1"
  shift
  printf '\n%s (%s entries):\n' "$label" "$#"
  printf '  %s\n' "$@"
}

if $dry_run; then
  $yay_bootstrap && echo "Opt-in: install yay from a reviewed AUR PKGBUILD"

  [[ "$profile" == desktop || "$profile" == all ]] &&
    print_list 'Arch desktop packages' "${desktop[@]}"

  [[ "$profile" == development || "$profile" == all ]] &&
    print_list 'Arch development packages' "${development[@]}"

  [[ "$profile" == flatpaks || "$profile" == all ]] &&
    print_list 'Flatpak application IDs' "${flatpak_apps[@]}"

  if ((${#aur_packages[@]} > 0)); then
    print_list 'AUR packages' "${aur_packages[@]}"
  fi

  exit 0
fi

if [[ "$(
  . /etc/os-release
  echo "$ID"
)" != arch ]]; then
  echo 'ERROR: This installer must be run on Arch Linux.' >&2
  exit 1
fi

# Identify missing AUR dependencies before changing the system.
missing_aur=()

for package in "${aur_packages[@]}"; do
  if ! pacman -Q "$package" >/dev/null 2>&1; then
    missing_aur+=("$package")
  fi
done

if ((${#missing_aur[@]} > 0)); then
  if ! command -v paru >/dev/null 2>&1 &&
    ! command -v yay >/dev/null 2>&1 &&
    ! $yay_bootstrap; then
    echo 'ERROR: Required AUR packages are missing.' >&2
    printf '  %s\n' "${missing_aur[@]}" >&2
    echo 'Install a reviewed AUR helper or rerun with --yay.' >&2
    exit 1
  fi
fi

# Upgrade the system together with package installation to avoid
# partial upgrades. Already-installed packages are skipped by --needed.
if [[ "$profile" == desktop || "$profile" == all ]]; then
  sudo pacman -Syu --needed "${desktop[@]}"
fi

if [[ "$profile" == development || "$profile" == all ]]; then
  sudo pacman -Syu --needed "${development[@]}"
fi

# yay comes from the AUR, not pacman.
# Bootstrap only with explicit --yay.
if $yay_bootstrap; then
  if command -v yay >/dev/null 2>&1; then
    echo 'yay already installed; skipping bootstrap.'
  else
    sudo pacman -Syu --needed git base-devel

    yay_build_dir="$(mktemp -d)"
    trap 'rm -rf -- "$yay_build_dir"' EXIT

    git clone https://aur.archlinux.org/yay.git "$yay_build_dir/yay"

    echo "Review the source and PKGBUILD at: $yay_build_dir/yay"
    read -r -p 'Build and install yay? [y/N] ' answer

    case "$answer" in
    [yY] | [yY][eE][sS])
      (cd "$yay_build_dir/yay" && makepkg -si)
      ;;
    *)
      echo 'yay installation cancelled.'
      exit 1
      ;;
    esac
  fi
fi

# Install missing AUR dependencies as the normal user.
if ((${#missing_aur[@]} > 0)); then
  sudo pacman -Syu --needed git base-devel

  if command -v paru >/dev/null 2>&1; then
    paru -S --needed "${missing_aur[@]}"
  elif command -v yay >/dev/null 2>&1; then
    yay -S --needed "${missing_aur[@]}"
  else
    echo 'ERROR: No AUR helper available.' >&2
    exit 1
  fi
fi

# Verify all requested AUR dependencies are installed.
for package in "${aur_packages[@]}"; do
  if ! pacman -Q "$package" >/dev/null 2>&1; then
    printf 'ERROR: Required package not installed: %s\n' "$package" >&2
    exit 1
  fi
done

if [[ "$profile" == flatpaks || "$profile" == all ]]; then
  if ! command -v flatpak >/dev/null 2>&1; then
    sudo pacman -Syu --needed flatpak
  fi

  flatpak remote-add --user --if-not-exists \
    flathub https://dl.flathub.org/repo/flathub.flatpakrepo

  flatpak install --user --noninteractive -y \
    flathub "${flatpak_apps[@]}"
fi

echo 'Done. Requested packages installed. User services and configuration links unchanged.'
