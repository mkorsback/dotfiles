#!/usr/bin/env bash

# symlink.sh - Creates symlinks for dotfiles
# This script is idempotent and safe to run multiple times

# Be strict about error handling
# Exit on any error (-e), treat unset variables as errors (-u),
# and ensure pipelines fail if any command fails (-o pipefail).
set -euo pipefail
IFS=$'\n\t'

# Lightweight logging
info() { echo -e "ℹ️  $s\n" "$*" ; }
warn() { echo -e "⚠️  $s\n" "$*" >&2 ; }
error() { echo -e "❌  $s\n" "$*" >&2 ; exit 1 ; }
die() { error "$*" ; exit 1; }

echo "🔗 Creating symlinks for dotfiles..."

# Get the directory where this script is located
DOTFILES_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
info "Dotfiles dir: $DOTFILES_DIR"

for cmd in ln mkdir mv readlink pwd date; do
  if ! command -v "$cmd" &> /dev/null; then
    warn "Command not found: $cmd (this may cause failures on some systems)"
  fi
done

# Function to create symlink with backup
link_file() {
  local src="$1"
  local dest="$2"

  # Check if source file exists
  if [ ! -e "$src" ]; then
    warn "Source file not found: $src"
    return 1
  fi

  # Create parent directory for destination if needed
  mkdir -p "$(dirname "$dest")"

  # If destination exists and is not a symlink, back it up
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    backup="$dest.backup.$(date +%Y%m%d_%H%M%S)"
    echo "📦 Backing up existing file: $dest -> $backup"
    mv "$dest" "$backup"
  fi

  # Remove existing symlink if it exists
  if [ -L "$dest" ]; then
    rm "$dest"
  fi

  # Create symlink
  ln -sf "$src" "$dest"
  echo "✅ Linked: $dest -> $src"
}

# Function to conditionally link a file
try_link() {
  local src="$DOTFILES_DIR/$1"
  local dest="$HOME/$1"
  local description="$2"

  if [ -e "$src" ]; then
    if [ -n "$description" ]; then
      echo ""
      echo "$description"
    fi
    link_file "$src" "$dest" || warn "Failed to link $src -> $dest"
  else
    warn "Source file not found: $src"
  fi
}

# zsh configuration
try_link ".zshrc" "🐚 Linking zsh configuration..."

# git configuration
echo "🔧 Linking git configuration..."
try_link ".gitconfig" ""
try_link ".gitignore_global" ""

# vim configuration
try_link ".vimrc" "📝 Link vim configuration..."


echo ""
echo "✨ Symlinks created successfully!"
echo ""
echo "📝 Note: Some changes may require restarting your terminal or running:"
echo "   source ~/.zshrc"
