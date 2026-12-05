#!/usr/bin/env bash
#
# Opinionated macOS system preferences. Run by setup.sh, or on its own:
#
#   ~/.dotfiles/macos.sh
#
# Every setting is a plain `defaults write`, so this is safe to re-run.
# Some settings only take effect after logging out and back in.

set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
    echo "This script only supports macOS." >&2
    exit 1
fi

echo "==> Applying macOS preferences"

# --- Appearance ----------------------------------------------------------------
defaults write -g AppleInterfaceStyle -string Dark

# --- Keyboard --------------------------------------------------------------------
# Fast key repeat (lower is faster; the fastest settings in System Settings are
# KeyRepeat=2 and InitialKeyRepeat=15).
defaults write -g KeyRepeat -int 2
defaults write -g InitialKeyRepeat -int 15
# Holding a key repeats it instead of showing the accent picker (vim hjkl).
defaults write -g ApplePressAndHoldEnabled -bool false
# Don't "fix" typing: no auto-correct, smart quotes or smart dashes.
defaults write -g NSAutomaticSpellingCorrectionEnabled -bool false
defaults write -g NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write -g NSAutomaticDashSubstitutionEnabled -bool false

# --- Save & print dialogs --------------------------------------------------------
defaults write -g NSNavPanelExpandedStateForSaveMode -bool true
defaults write -g NSNavPanelExpandedStateForSaveMode2 -bool true
defaults write -g PMPrintingExpandedStateForPrint -bool true
defaults write -g PMPrintingExpandedStateForPrint2 -bool true

# --- Finder --------------------------------------------------------------------
defaults write -g AppleShowAllExtensions -bool true
defaults write com.apple.finder AppleShowAllFiles -bool true          # show dotfiles
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv    # list view
defaults write com.apple.finder _FXSortFoldersFirst -bool true
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false
# Don't litter network and USB drives with .DS_Store files.
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# --- Dock ------------------------------------------------------------------------
defaults write com.apple.dock autohide -bool false
defaults write com.apple.dock show-recents -bool false

# --- Screenshots -----------------------------------------------------------------
mkdir -p "$HOME/Pictures/Screenshots"
defaults write com.apple.screencapture location -string "$HOME/Pictures/Screenshots"
defaults write com.apple.screencapture type -string png

# Restart the affected apps so the changes show up now.
for app in Finder Dock SystemUIServer; do
    killall "$app" >/dev/null 2>&1 || true
done

echo "==> Done. Some settings (e.g. key repeat) apply after logging out and back in."
