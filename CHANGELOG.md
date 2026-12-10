# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- An optional supporter licence. **Support Ghostty Opacity…** in the panel opens a small window where you can buy a licence through Polar or paste a key. It unlocks nothing; every feature stays free. The window is ProKit's activation screen (English and Arabic), vendored at `vendor/pro-kit`.
- `scripts/check-pro-config.sh` checks the Polar ids in `ProConfig+GhosttyOpacity.swift`, and CI runs it.

## [1.1.0] - 2026-12-09

### Added

- App icon: a tinted-glass terminal window over a calm "wallpaper" with a sun, drawn by `scripts/make-icon.swift` into `Resources/AppIcon.icns`. Finder, Login Items and System Settings › Accessibility now show it instead of the generic icon.
- Homebrew install from source: `brew install 1-800-CASUALME/tap/ghostty-opacity`, started with `brew services start ghostty-opacity`.
- `build.sh --dest DIR` and `build.sh --adhoc` (ad hoc signing, no keychain changes) for Homebrew and CI.
- GitHub Actions build on `macos-latest` for every push and pull request.
- A note in the panel when the config can't be saved.
- README panel images, rendered from the app's own view by `scripts/render-panel.sh`.

### Changed

- One name everywhere: the panel header and Quit button now say "Ghostty Opacity" (they said "Ghostty & cmux" and "Quit Terminal Opacity"). The executable is `ghostty-opacity`.
- Background Blur and Launch at Login are system switches on the right, lined up with the slider values.
- Blur Intensity no longer shows a row of 40 tick marks; it still moves in whole steps.
- The opacity readout uses the system percent format, ready for other languages.
- `build.sh` builds in a scratch folder and only replaces the installed app once the build succeeds, targets macOS 13 to match `LSMinimumSystemVersion`, and restarts the app if that copy was running.
- If a second copy starts while one is running, it quits.
- When started by `brew services`, the panel shows that instead of the Launch at Login switch.

### Fixed

- VoiceOver: the Opacity and Blur Intensity sliders, both switches and the menu bar item now have names. The menu bar item used to be read as "circle.lefthalf.filled".
- The Accessibility note now disappears on its own once permission is granted, instead of staying until the panel is reopened.
- Launch at Login shows the real state if registering fails.
- Replaced the deprecated `cornerRadius` modifier on the permission note.

## [1.0.0] - 2026-09-16

### Added

- Menu bar app with live sliders for Ghostty's `background-opacity` and `background-blur`.
- Config writing that updates only those two keys in `~/.config/ghostty/config`, preserving the rest of the file.
- Live reload for both Ghostty and cmux by sending each running process its `Cmd+Shift+,` Reload Configuration shortcut via `CGEvent.postToPid()`, without stealing focus.
- Launch at Login toggle backed by `SMAppService`.
- In-app Accessibility permission banner with a shortcut to the relevant System Settings pane.
- `build.sh`, which compiles the app, assembles the bundle, installs it to `~/Applications`, and provisions a persistent self-signed code-signing certificate so the Accessibility grant survives rebuilds.

[1.1.0]: https://github.com/1-800-CASUALME/ghostty-opacity/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/1-800-CASUALME/ghostty-opacity/releases/tag/v1.0.0
