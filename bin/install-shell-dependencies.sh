#!/usr/bin/env bash
# SugaCoded — reproducible Zsh dependencies for Arch and Fedora.
set -euo pipefail

if ((EUID == 0)); then
  echo "ERROR: Run this script as your normal user."
  exit 1
fi

for cmd in git zsh; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: Missing dependency: $cmd"
    exit 1
  fi
done

install_repo() (
  local name="$1"
  local url="$2"
  local revision="$3"
  local destination="$4"

  printf '\n=== %s ===\n' "$name"

  if [[ -e "$destination" || -L "$destination" ]]; then
    echo "Already exists: $destination"

    if [[ -e "$destination/.git" ]]; then
      local current
      current="$(git -C "$destination" rev-parse HEAD)"

      if [[ "$current" == "$revision" ]]; then
        echo "Installed revision matches."
      else
        echo "WARNING: Installed revision differs."
        echo "Expected: $revision"
        echo "Current:  $current"
      fi
    else
      echo "WARNING: Existing path is not a Git repository."
    fi

    echo "Preserving existing installation."
    exit 0
  fi

  mkdir -p "$(dirname "$destination")"

  local staging
  staging="$(mktemp -d "$(dirname "$destination")/.shell-install.XXXXXXXX")"
  trap 'rm -rf -- "$staging"' EXIT

  git clone --no-checkout "$url" "$staging/repo"
  git -C "$staging/repo" checkout --detach "$revision"

  mv -T -- "$staging/repo" "$destination"

  echo "Installed: $destination"
)

ZSH_DIR="$HOME/.oh-my-zsh"
CUSTOM_DIR="$ZSH_DIR/custom"

install_repo \
  "Oh My Zsh" \
  "https://github.com/ohmyzsh/ohmyzsh.git" \
  "9112b53fa8b5ab556c7c893aa8be8a247ac512a0" \
  "$ZSH_DIR"

install_repo \
  "Powerlevel10k" \
  "https://github.com/romkatv/powerlevel10k.git" \
  "604f19a9eaa18e76db2e60b8d446d5f879065f90" \
  "$CUSTOM_DIR/themes/powerlevel10k"

install_repo \
  "Zsh Autosuggestions" \
  "https://github.com/zsh-users/zsh-autosuggestions.git" \
  "85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5" \
  "$CUSTOM_DIR/plugins/zsh-autosuggestions"

install_repo \
  "Zsh Syntax Highlighting" \
  "https://github.com/zsh-users/zsh-syntax-highlighting.git" \
  "1d85c692615a25fe2293bdd44b34c217d5d2bf04" \
  "$CUSTOM_DIR/plugins/zsh-syntax-highlighting"

printf '\nShell dependency setup complete.\n'
