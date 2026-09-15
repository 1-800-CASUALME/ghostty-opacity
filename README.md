# ghostty-opacity

A small macOS menu bar app that gives [Ghostty](https://ghostty.org) live sliders for background opacity and blur — and drives [cmux](https://github.com/manaflow-ai/cmux) at the same time, since cmux embeds Ghostty's terminal engine and reads the same config file.

Ghostty is configured entirely through a plain text file and ships no settings GUI. Adjusting transparency normally means opening `~/.config/ghostty/config`, editing a number, saving, and reloading — then repeating that until it looks right. This puts two sliders in your menu bar instead.

## What it does

- **Opacity** slider (15–100%), written as Ghostty's `background-opacity`
- **Background blur** toggle with an intensity slider (1–40), written as `background-blur`
- Edits only those two keys in `~/.config/ghostty/config` and leaves the rest of your config untouched
- Pushes changes to every running Ghostty **and** cmux process by sending each one its own Reload Configuration shortcut (`Cmd+Shift+,`) — applied live, without stealing focus from what you're doing
- Optional **Launch at Login**, toggled from the same menu

## Requirements

| | Version |
|---|---|
| macOS | 13.0 or later (developed and tested on 26.3.2) |
| Xcode Command Line Tools | Swift 6.0+ (tested with Swift 6.3.3) |
| Ghostty | 1.0+ (tested with 1.3.1) |
| cmux | Optional — tested with 0.64.17 |

macOS 13 is the floor because the app uses SwiftUI's `MenuBarExtra` and `SMAppService`. Neither Ghostty nor cmux is required at build time; the app simply skips whichever isn't running.

## Installation

```bash
git clone https://github.com/1-800-CASUALME/ghostty-opacity.git
cd ghostty-opacity
./build.sh
```

`build.sh` compiles the app, assembles a `.app` bundle, signs it, and installs it to `~/Applications/Ghostty Opacity.app`. Then launch it:

```bash
open -a "$HOME/Applications/Ghostty Opacity.app"
```

A half-filled circle icon appears in your menu bar. It has no Dock icon by design (`LSUIElement`).

## First-run setup

The app needs **Accessibility** permission once. It uses it for exactly one thing: sending the `Cmd+Shift+,` reload keystroke to Ghostty and cmux so your changes appear immediately instead of on the next restart.

1. Click the menu bar icon — a yellow banner will prompt for the permission.
2. Click **Open System Settings**, then enable **Ghostty Opacity** under Privacy & Security → Accessibility.
3. Reopen the menu and drag a slider. Any running Ghostty/cmux window updates live.

Without the permission, the app still writes your config correctly — you just have to press `Cmd+Shift+,` in each terminal yourself to see the change.

## How it works

Ghostty reads its config from `~/.config/ghostty/config`, and cmux reads the *same file* for terminal appearance (its own CLI documents this: *"Ghostty config lives at ~/.config/ghostty/config (controls terminal transparency, blur, font, theme, keybinds, etc.)"*). So one file write covers both apps, and one reload nudge per running app makes it visible.

The reload is delivered with `CGEvent.postToPid()`, targeting each app's process directly rather than posting a global keystroke — which is why adjusting a slider doesn't pull focus away from whatever you're typing in.

### About the code signature

`build.sh` creates a self-signed code-signing certificate in your login keychain on first run and reuses it for every later build. This is deliberate, not incidental complexity.

An ad-hoc signature (`codesign --sign -`) pins the app's identity to the binary's content hash, so **every rebuild looks like a brand new app to macOS** and silently invalidates the Accessibility grant — the checkbox stays checked in System Settings while the permission does nothing. A persistent certificate makes the designated requirement reference the certificate instead of the hash, so the grant survives rebuilds.

## Known limitations

- **Opacity does not apply in macOS native fullscreen.** This is Ghostty's own documented behavior, not something this app controls — per Ghostty's config docs: *"On macOS, background opacity is disabled when the terminal enters native fullscreen. This is because the background becomes gray and it can cause widgets to show through which isn't generally desirable."* Ghostty offers `macos-non-native-fullscreen = true` as a workaround, but native tabs stop working in fullscreen when it's on, and Ghostty must be fully quit and relaunched (not just reloaded) for window-level changes like this to take effect.
- **Ghostty and cmux share one setting.** Because they read the same config file, they cannot currently be given different opacity values from this app.
- **Not sandboxed and not notarized.** It is a local build signed by your own machine, intended to be built from source rather than distributed as a binary.

## Uninstall

```bash
rm -rf "$HOME/Applications/Ghostty Opacity.app"
```

If you enabled Launch at Login, turn it off from the menu first. To also drop the settings this app wrote, remove the `background-opacity` and `background-blur` lines from `~/.config/ghostty/config`. The self-signed certificate can be deleted from Keychain Access by searching for "Ghostty Opacity Local Signing".

## License

MIT — see [LICENSE](LICENSE).
