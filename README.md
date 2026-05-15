# noTunes-ZoomMute
Simple script to generate/compile an Apple Script into an app that is invoked by noTunes to Mute/Unmute Zoom


## Concept

macOS natively routes unhandled Bluetooth media events (Play/Pause) from headsets (e.g., AirPods, Beats) to the system Remote Control Daemon (`rcd`), which defaults to launching `Music.app`.

This deployment script provisions a user-space environment to intercept these `rcd` events and redirect them to toggle the Mute/Unmute state in Zoom. It relies on [noTunes](https://github.com/tombonez/noTunes) as the interception daemon and a locally compiled AppleScript bundle to handle execution logic.

## Architecture

1. **noTunes Daemon:** Intercepts the execution call to `Music.app`.
2. **Event Redirection:** Maps the interception event to a custom application bundle (`~/Applications/ZoomMute.app`).
3. **Execution Injection:** `ZoomMute.app` forces Zoom to the foreground and injects the global mute toggle shortcut (`Shift + Command + A`) via the macOS `System Events` API.

## Prerequisites

* **macOS:** Tested on macOS 26 (Tahoe).
* **Package Manager:** [Homebrew](https://brew.sh/) must be installed and accessible in the user's `$PATH`.
* **Zoom Configuration:** "Enable Global Shortcut" for Mute/Unmute should be checked in Zoom desktop client preferences to mitigate foreground context switching friction.

## Installation

Execute the provisioning script strictly as the standard user. **Do not run via `sudo**`. Running as root will break POSIX ownership of the `.app` bundle and induce Transparency, Consent, and Control (TCC) authorization failures.

```bash
curl -sO https://raw.githubusercontent.com/your-org/zoommute/main/install.sh
chmod +x install.sh
./install.sh

```

## Post-Installation: TCC / Accessibility Authorization (MANDATORY)

macOS zero-trust architecture strictly blocks synthetic keystroke injections. The script will deploy successfully, but the operational goal will fail on first execution without manual authorization or a pre-deployed MDM PPPC payload.

1. Press the headset play/pause button once. macOS will trigger a security block.
2. Navigate to **System Settings > Privacy & Security > Accessibility**.
3. Toggle the switch to authorize `ZoomMute.app` to control the computer.

## OS-Specific Behaviors & Mitigation

* **macOS 15 (Sequoia) & macOS 26 (Tahoe) Code Signing:** The installation script locally codesigns the generated `ZoomMute.app` ad-hoc binary (`codesign --force --deep --sign -`). This anchors the signature to prevent the OS from revoking TCC Accessibility grants across background security updates or system reboots.
* **macOS 26 (Tahoe) UI Focus Timings:** Tahoe utilizes a modified window composition engine. The generated AppleScript includes a strict `delay 0.2` between the `activate` call and the keystroke injection to prevent input dropping due to window server animation delays.
* **Background Task Management (BTM):** The script dynamically appends `noTunes` to the user's Login Items. On macOS 13+, this natively triggers a "Background Item Added" system notification. This is expected behavior and cannot be suppressed without an MDM profile.

## Teardown & Uninstallation

To cleanly revert the system to default behavior:

```bash
# Terminate the daemon
osascript -e 'quit app "noTunes"'

# Remove user-space application and preferences
rm -rf "$HOME/Applications/ZoomMute.app"
defaults delete digital.twisted.noTunes

# Remove from Login Items
osascript -e 'tell application "System Events" to delete login item "noTunes"'

# Uninstall dependencies
brew uninstall --cask notunes

```
