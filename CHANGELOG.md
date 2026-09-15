# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-09-16

### Added

- Menu bar app with live sliders for Ghostty's `background-opacity` and `background-blur`.
- Config writing that updates only those two keys in `~/.config/ghostty/config`, preserving the rest of the file.
- Live reload for both Ghostty and cmux by sending each running process its `Cmd+Shift+,` Reload Configuration shortcut via `CGEvent.postToPid()`, without stealing focus.
- Launch at Login toggle backed by `SMAppService`.
- In-app Accessibility permission banner with a shortcut to the relevant System Settings pane.
- `build.sh`, which compiles the app, assembles the bundle, installs it to `~/Applications`, and provisions a persistent self-signed code-signing certificate so the Accessibility grant survives rebuilds.

[1.0.0]: https://github.com/1-800-CASUALME/ghostty-opacity/releases/tag/v1.0.0
