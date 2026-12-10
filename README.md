<p align="center"><img src="docs/icon.png" width="128" height="128" alt=""></p>

# ghostty-opacity

**Ghostty Opacity** is a small macOS menu bar app that gives [Ghostty](https://ghostty.org) live sliders for background opacity and blur. It drives [cmux](https://github.com/manaflow-ai/cmux) at the same time, since cmux embeds Ghostty's terminal engine and reads the same config file.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/panel-dark.png">
    <img src="docs/panel-light.png" width="316" alt="The Ghostty Opacity panel: an Opacity slider at 82%, a Background Blur switch turned on, a Blur Intensity slider at 20, a Launch at Login switch and a Quit button.">
  </picture>
</p>

<p align="center"><sub>Rendered from the app's own SwiftUI view by <code>scripts/render-panel.sh</code>, not a live screenshot. On your Mac the panel sits under the menu bar icon, on the system's menu material, in your accent colour.</sub></p>

## What it does

Ghostty has no settings window: transparency lives in `~/.config/ghostty/config`, so getting it right means editing a number, saving, reloading, and doing it again. Ghostty Opacity puts that in your menu bar instead.

- **Opacity** slider (15–100%), written as Ghostty's `background-opacity`
- **Background Blur** switch with an intensity slider (1–40), written as `background-blur`
- Changes only those two keys in `~/.config/ghostty/config` and leaves the rest of your config alone
- Every running Ghostty **and** cmux window updates live, without taking focus from what you're typing
- Optional **Launch at Login**

## Install

### Homebrew

```bash
brew install 1-800-CASUALME/tap/ghostty-opacity
brew services start ghostty-opacity
```

The first line builds the app from source on your Mac, which takes about a minute. The second starts it now and at every login. To start it just this once, use `brew services run ghostty-opacity` instead.

**Why it builds from source.** The app isn't signed with an Apple Developer ID or notarised. A Homebrew cask that downloads a ready-made app would be quarantined and blocked by Gatekeeper, and Homebrew has removed `--no-quarantine`, the old way around that. A formula that builds on your own Mac sidesteps the problem honestly: nothing downloaded ever runs, and you can read every line it compiles. Homebrew already requires the Xcode Command Line Tools, which is all the build needs.

**Updating.** `brew upgrade ghostty-opacity` rebuilds it, and `brew services` restarts it. Each build is a new app as far as macOS is concerned, so after an upgrade turn **Ghostty Opacity** off and on again in System Settings › Privacy & Security › Accessibility.

### From source

```bash
git clone https://github.com/1-800-CASUALME/ghostty-opacity.git
cd ghostty-opacity
./build.sh
open ~/Applications/"Ghostty Opacity.app"
```

`build.sh` compiles the app, signs it with a certificate kept in your login keychain (see [About the code signature](#about-the-code-signature)) and installs it to `~/Applications`. If that copy is already running, it restarts it on the new build. The first time, macOS may ask whether `codesign` can use that certificate's key: choose **Always Allow**.

### Requirements

| | Version |
|---|---|
| macOS | 13.0 or later (developed and tested on 26.3.2) |
| Xcode Command Line Tools | Swift 6.0+ (tested with Swift 6.3.3) |
| Ghostty | 1.0+ (tested with 1.3.1) |
| cmux | Optional, tested with 0.64.17 |

Neither Ghostty nor cmux is needed to build. The app skips whichever isn't running.

## First run

A half-filled circle appears in your menu bar. The app has no Dock icon by design.

The app needs **Accessibility** permission once. It uses it for exactly one thing: sending the Reload Configuration shortcut (`Cmd+Shift+,`) to Ghostty and cmux so your changes show up immediately.

1. Click the menu bar icon. A yellow note asks for the permission.
2. Click **Open System Settings**, then turn on **Ghostty Opacity** under Privacy & Security › Accessibility. The note goes away on its own within a couple of seconds.
3. Drag a slider. Every open Ghostty and cmux window updates live.

Without the permission the app still writes your config correctly. You just have to press `Cmd+Shift+,` in each terminal yourself to see the change.

## How it works

Ghostty reads its config from `~/.config/ghostty/config`, and cmux reads the *same file* for terminal appearance (its own CLI says so: *"Ghostty config lives at ~/.config/ghostty/config (controls terminal transparency, blur, font, theme, keybinds, etc.)"*). So one write covers both apps, and one reload nudge per running app makes it visible.

The reload goes out with `CGEvent.postToPid()`, aimed at each app's process rather than posted as a global keystroke. That's why dragging a slider doesn't pull focus away from what you're typing.

### About the code signature

When you build from source, `build.sh` creates a self-signed code-signing certificate in your login keychain on the first run and reuses it for every later build. This is deliberate.

An ad hoc signature (`codesign --sign -`) pins the app's identity to the binary's content hash, so **every rebuild looks like a brand new app to macOS** and quietly cancels the Accessibility grant: the switch stays on in System Settings while the permission does nothing. A persistent certificate ties the identity to the certificate instead, so the grant survives rebuilds.

Homebrew builds can't touch your keychain, so the formula signs ad hoc (`./build.sh --adhoc`). That's why a Homebrew upgrade needs the Accessibility switch flipped once.

## Known limitations

- **Opacity doesn't apply in macOS native fullscreen.** This is Ghostty's own documented behaviour: *"On macOS, background opacity is disabled when the terminal enters native fullscreen. This is because the background becomes gray and it can cause widgets to show through which isn't generally desirable."* Ghostty offers `macos-non-native-fullscreen = true` as a workaround, but native tabs stop working in fullscreen with it on, and Ghostty must be fully quit and relaunched for that setting to take effect.
- **Ghostty and cmux share one setting.** They read the same config file, so they can't have different opacity values.
- **Not sandboxed or notarised.** You build it on your own Mac, from source.

## Uninstall

Homebrew:

```bash
brew services stop ghostty-opacity
brew uninstall ghostty-opacity
```

From source: turn off Launch at Login in the menu first, then

```bash
rm -rf ~/Applications/"Ghostty Opacity.app"
```

To drop the settings the app wrote, remove the `background-opacity` and `background-blur` lines from `~/.config/ghostty/config`. The self-signed certificate can be deleted in Keychain Access: search for "Ghostty Opacity Local Signing".

## Development

- `./build.sh --help` lists the build options (`--dest`, `--adhoc`).
- `swift scripts/make-icon.swift` redraws the app icon into `Resources/AppIcon.icns` and `docs/icon.png`.
- `scripts/render-panel.sh` redraws the panel images in `docs/`.
- The Polar ids for the supporter licence live in `ProConfig+GhosttyOpacity.swift`. `scripts/check-pro-config.sh` checks them after a change.
- ProKit is a `git subtree` at `vendor/pro-kit`, so release tarballs and the Homebrew formula carry it. To move to a newer ProKit: `git subtree pull --prefix=vendor/pro-kit https://github.com/1-800-CASUALME/pro-kit.git <tag> --squash`.
- CI builds every push and pull request on `macos-latest`.

## Support

Ghostty Opacity is free and open source, and nothing in it is locked. If it's useful to you, an optional $4.99 supporter licence, sold through [Polar](https://polar.sh), says thanks: click **Support Ghostty Opacity…** in the panel, then **Buy**. Paste the key you get into the same window. It works on up to 3 Macs and unlocks nothing extra, because there is nothing to unlock.

The app only talks to Polar while that window is open. The licence screen comes from [ProKit](https://github.com/1-800-CASUALME/pro-kit), vendored in `vendor/pro-kit`.

## License

MIT. See [LICENSE](LICENSE).
