#! /bin/sh

# Generate AppleScript payload for Zoom event redirection
cat << 'EOF' > /tmp/ZoomMute.applescript
if application "zoom.us" is running then
    tell application "zoom.us" to activate
    delay 0.2
    tell application "System Events"
        keystroke "a" using {shift down, command down}
    end tell
end if
EOF

# Establish user-space application directory
mkdir -p "$HOME/Applications"

# Compile strictly in user-space to inherit proper POSIX ownership
osacompile -o "$HOME/Applications/ZoomMute.app" /tmp/ZoomMute.applescript
codesign --force --deep --sign - "$HOME/Applications/ZoomMute.app"

# Install noTunes daemon via Homebrew
brew install --cask notunes

# Map the daemon execution target to the custom applet
defaults write digital.twisted.noTunes replacement "$HOME/Applications/ZoomMute.app"

# Set noTunes to user Login Items for persistence across reboots
osascript << 'EOF'
tell application "System Events"
    if not (exists login item "noTunes") then
        make new login item at end of login items with properties {name: "noTunes", path: "/Applications/noTunes.app", hidden: false}
    end if
end tell
EOF

# Initialize daemon for the current session
open -a noTunes

# Output explicit TCC requirement to the deploying engineer
cat << 'EOF'
======================================================================
ACTION REQUIRED: TCC / ACCESSIBILITY AUTHORIZATION
macOS will strictly block the keystroke injection until authorized.

1. Press the headset button once to trigger the initial OS block.
2. Navigate to System Settings > Privacy & Security > Accessibility.
3. Toggle the switch to allow 'ZoomMute.app' to control your computer.
======================================================================
EOF
