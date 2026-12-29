#!/usr/bin/env bash
# shellcheck shell=bash
# shellcheck source=./scripts/common.bash
source "$(dirname "$0")/common.bash"

[ "$(uname)" != "Darwin" ] && exit

touch "$HOME/.hushlogin"

# Finder
defaults write com.apple.finder AppleShowAllFiles -bool true
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Keyboard
# keyboard navigation; macOS 14 and later use 2 for on (3 was the older value)
defaults write NSGlobalDomain AppleKeyboardUIMode -int 2
defaults write NSGlobalDomain com.apple.keyboard.fnState -bool true

# Trackpad
defaults write NSGlobalDomain com.apple.trackpad.scaling -float 2.0

# Text input
defaults write -g NSAutomaticSpellingCorrectionEnabled -bool false
defaults write -g WebAutomaticSpellingCorrectionEnabled -bool false
defaults write -g NSAutomaticCapitalizationEnabled -bool false
defaults write -g NSAutomaticPeriodSubstitutionEnabled -bool false
defaults write -g NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write -g NSAutomaticDashSubstitutionEnabled -bool false

# Dock
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 35
defaults write com.apple.dock magnification -bool false

# Mission Control
defaults write com.apple.dock wvous-br-corner -int 1
defaults write com.apple.dock wvous-br-modifier -int 0

# Turn off the Mission Control, application windows and move left/right a space
# shortcuts. -dict-add also works on a new Mac, where these entries don't exist yet.
for key in 32 33 79 81; do
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys \
        -dict-add "$key" '<dict><key>enabled</key><false/></dict>'
done
ACTIVATE_SETTINGS=/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings
[ -x "$ACTIVATE_SETTINGS" ] && "$ACTIVATE_SETTINGS" -u

# Disable .DS_Store on network disks
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true

# Screen capture
defaults write com.apple.screencapture location ~/Downloads
defaults write com.apple.screencapture disable-shadow -bool true
defaults write com.apple.screencapture show-thumbnail -bool true

# Weekly maintenance check (notify only)
AGENT_LABEL="local.mac-weekly"
AGENT_SRC="$DOTFILES/config/launchd/mac-weekly.plist"
AGENT_DST="$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"
mkdir -p "$HOME/.local/bin" "$HOME/Library/LaunchAgents"
ln -snfv "$DOTFILES/.bin/mac-weekly" "$HOME/.local/bin/mac-weekly"
# Spotlight exclusions are added by hand; mac-weekly reports the ones missing
ln -snfv "$DOTFILES/.bin/spotlight-check" "$HOME/.local/bin/spotlight-check"
if ! cmp -s "$AGENT_SRC" "$AGENT_DST" || ! launchctl print "gui/$(id -u)/$AGENT_LABEL" >/dev/null 2>&1; then
    cp "$AGENT_SRC" "$AGENT_DST"
    launchctl bootout "gui/$(id -u)/$AGENT_LABEL" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$AGENT_DST" || echo "Failed to load $AGENT_LABEL."
fi

killall Dock
killall Finder
killall SystemUIServer

# Enable Touch ID for sudo
FILE="/etc/pam.d/sudo_local"
if [ ! -e "$FILE" ]; then
    echo "Creating $FILE ..."
    sudo tee "$FILE" > /dev/null <<'EOF'
# sudo_local: local config file which survives system update and is included for sudo
# uncomment following line to enable Touch ID for sudo
auth       sufficient     pam_tid.so
EOF
    echo "$FILE created successfully."
else
    echo "$FILE already exists. Skipping."
fi

# Install Rosetta 2 (macOS 27 is the last release that runs Intel apps with it)
if [ "$(uname -m)" = "arm64" ] && [ ! -e /Library/Apple/usr/share/rosetta/rosetta ]; then
  echo "Installing Rosetta 2..."
  sudo softwareupdate --install-rosetta --agree-to-license
fi
