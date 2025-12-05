#!/usr/bin/env bash

# bootstrap.sh - Initial setup script for a new Mac
# Run this first on a fresh macOS installation

set -euo pipefail # Exit on error, treat unset vars as errors, fail on pipe errors
IFS=$'\n\t'

echo "🚀 Starting macOS bootstrap process..."

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
  echo "❌ This script is only for macOS"
  exit 1
fi

# Get the directory where this script is located
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "📁 Dotfiles directory: $DOTFILES_DIR"

# Install Xcode Command Line Tools
echo ""
echo "📦 Installing Xcode Command Line Tools..."
if ! xcode-select -p &>/dev/null; then
  # Start the installation (may open a GUI prompt)
  xcode-select --install || true
  echo "⏳ Waiting for Xcode Command Line Tools to finish installing..."
  # Wait until the tools are available (user may need to interact with installer)
  while ! xcode-select -p &>/dev/null; do
    sleep 5
  done
  echo "✅ Xcode Command Line Tools are installed"
else
  echo "✅ Xcode Command line Tools already installed"
fi

echo ""
echo "🍺 Installing Homebrew..."
if ! command -v brew &>/dev/null; then
  # Ensure network before attempting curl-based installs
  if curl -fsS --head https://raw.githubusercontent.com/ >/dev/null 2>&1; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  else
    echo "⚠️ Network unavailable; skipping Homebrew installation"
  fi

  # Add Homebrew to PATH for Apple Silicon Macs
  if [[ $(uname -m) == 'arm64' ]]; then
    echo "Adding Homebrew to PATH for Apple Silicon..."
    # Avoid duplicate entries (match literal path)
    if ! grep -q '/opt/homebrew/bin/brew shellenv' ~/.zprofile 2>/dev/null; then
      echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >>~/.zprofile
    fi
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
else
  echo "✅ Homebrew already installed"
fi

# Update Homebrew
echo ""
echo "🔄 Updating Homebrew..."
if command -v brew &>/dev/null; then
  brew update
else
  echo "⚠️  Homebrew not found in $PATH, skipping update"
fi

# Run symlink script to create symlinks
# This must happen before Oh My Zsh installation so that .zshrc doesn't get overwritten
echo ""
echo "🔗 Creating symlinks for dotfiles..."
if [ -f "$DOTFILES_DIR/symlink.sh" ]; then
  bash "$DOTFILES_DIR/symlink.sh"
else
  echo "⚠️ symlink.sh not found"
fi

# Install Oh My Zsh
echo ""
echo "🎨 Installing Oh My Zsh..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
  echo "✅ Oh My Zsh installed"
else
  echo "✅ Oh My Zsh already installed"
fi

# Install useful Oh My Zsh plugins
echo ""
echo "🔌 Installing Oh My Zsh plugins..."

if ! command -v git &>/dev/null; then
  echo "⚠️ git not found; skipping installation. INstall git to enable plugin installation."
else
  # zsh-syntax-highlighting
  if [ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting" ]; then
    git clone --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting.git "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting"
    echo "✅ zsh-syntax-highlighting installed"
  else
    echo "✅ zsh-syntax-highlighting already installed"
  fi

  # zsh-autosuggestion
  if [ ! -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions" ]; then
    git clone --depth 1 https://github.com/zsh-users/zsh-autosuggestions "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions"
    echo "✅ zsh-autosuggestions installed"
  else
    echo "✅ zsh-autosuggestion already installed"
  fi
fi

# Install NVM (Node Version Manager)
# Not installing using Homebrew as per nvm documentation
echo ""
echo "📦 Installing NVM (Node Version Manager)..."
if [ ! -d "$HOME/.nvm" ]; then
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash

  echo "✅ nvm installed"
else
  echo "✅ nvm already installed"
fi

# Load NVM
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# Install Node.js LTS via NVM
echo ""
echo "📦 Installing Node.js LTS..."
if command -v nvm &>/dev/null; then
  nvm install --lts
  nvm use --lts
  nvm alias default node
  echo "✅ Node.js $(node --version) installed"
else
  echo "⚠️  NVM not found, skipping Node installation"
fi

# Install packages from Brewfile
echo ""
echo "📦 Installing packages from Brewfile..."
if [ -f "$DOTFILES_DIR/Brewfile" ]; then
  brew bundle install --file="$DOTFILES_DIR/Brewfile"
else
  echo "⚠️ Brewfile not found at $DOTFILES_DIR/Brewfile"
fi

# Set zsh as default shell
echo ""
echo "🐚 Setting zsh as default shell..."
if [ "$SHELL" != "$(command -v zsh)" ]; then
  if chsh -s "$(command -v zsh)"; then
    echo "✅ Default shell set to zsh"
  else
    echo "⚠️ Failed to change default shell with chsh; you may need to run it manually: chsh -s \"$(command -v zsh)\""
  fi
else
  echo "✅ zsh is already the default shell"
fi

# Apply macOS defaults
echo ""
echo "⚙️  Applying macOS defaults..."
if [ -f "$DOTFILES_DIR/macos_defaults.sh" ]; then
  bash "$DOTFILES_DIR/macos_defaults.sh"
else
  echo "⚠️ $DOTFILES_DIR/macos_defaults.sh not found"
fi

echo ""
echo "✨ Bootstrap complete!"
echo ""
echo "📝 Next steps:"
echo "    1. Restart your terminal (or run: source ~/.zshrc)"
echo "    2. Review and customize your dotfiles as needed"
echo "    3. You may need to restart your Mac for some changes to take effect"
echo ""
echo "🎉 Happy coding!"
