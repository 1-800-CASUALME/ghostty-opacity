# ghostty-opacity design library

This file describes how the app looks and behaves today, taken from `main.swift` (the only
source file). Anyone changing the UI should read it first and keep to it. The same tokens are
in `design/tokens.json`. Line numbers refer to `main.swift` at the commit this file was added.

## Purpose and personality

A menu bar knob that sets terminal transparency. Two sliders and a toggle, live in Ghostty and cmux
together, with nothing else on screen. It should feel like part of macOS, not an app with a look of
its own.

Who it is for: people who run Ghostty or cmux on a Mac and would rather drag a slider than edit
`~/.config/ghostty/config` and reload.

## Tokens

### Colour

The app sets one colour. Everything else is a system style that macOS resolves at run time.

| Token | Source | Light | Dark | Used for |
|---|---|---|---|---|
| `warning.fill` | `Color.yellow.opacity(0.15)` (158) | `#FFCC00` at 15% (`#FFCC0026`) | `#FFD60A` at 15% (`#FFD60A26`) | Background of the Accessibility permission banner. The only colour in the app. |
| `text.primary` | default foreground | `#000000` at 85% | `#FFFFFF` at 85% | Header, row labels, toggle labels, Quit |
| `text.secondary` | `.foregroundStyle(.secondary)` (150, 167, 193) | `#000000` at 50% | `#FFFFFF` at 55% | Live value readouts ("72%", "20"), banner explanation |
| `accent` | not set; system accent | user's accent (default `#007AFF`) | user's accent (default `#0A84FF`) | Slider fill, switch-on state, as drawn by AppKit |

The hex values are the macOS 15 reference for designers. macOS 26 changes some system colours
slightly. Never hard-code them in the app: use the semantic style.

### Type

All system font (SF Pro). No custom sizes.

| Token | SwiftUI | Used for |
|---|---|---|
| `title` | `.headline` | "Ghostty & cmux" header (142) |
| `banner.title` | `.caption` + `.bold()` | "Accessibility permission needed" (147) |
| `banner.body` | `.caption2` | Banner explanation (149) |
| `banner.action` | `.caption` | "Open System Settings" button (155) |
| `body` | default (`.body`) | Row labels, toggles, Quit |
| `value` | `.body` + `.monospacedDigit()` | "72%", "20" readouts, so digits don't jitter while dragging (168, 194) |

### Spacing and size

| Token | Value | Where |
|---|---|---|
| `panel.width` | 260 pt | Fixed panel width (235) |
| `panel.padding` | 16 pt | All sides (234) |
| `stack.gap` | 14 pt | Between rows in the panel (141) |
| `row.gap` | 4 pt | Label row to its slider; banner title to body to button (145, 162, 188) |
| `banner.padding` | 8 pt | Inside the permission banner (157) |

### Radii

| Token | Value | Where |
|---|---|---|
| `banner.radius` | 6 pt | Permission banner (159) |

### Materials and Liquid Glass

No code sets a material or calls `glassEffect`. The panel is a `MenuBarExtra` with
`.menuBarExtraStyle(.window)` (250), so the menu bar panel background, and the Liquid Glass look of
sliders and switches on macOS 26, come from the system. Keep it that way: the panel is the material,
and nothing inside it should add a second one.

### Shadows

None.

### Motion

| Token | Value | Where |
|---|---|---|
| `save.debounce` | 120 ms (`asyncAfter(.now() + 0.12)`) | Slider drags write the config once the drag settles (66) |
| `blur.reveal` | none | The Blur Intensity row appears and disappears without animation when the toggle changes (187) |

The toggle writes at once (`save()`, 183). Only sliders are debounced.

### Value ranges

| Control | Range | Step | Shown as | Written as |
|---|---|---|---|---|
| Opacity | 0.15 to 1.0 | continuous | `Int(opacity * 100)%` | `background-opacity = 0.72` (`%.2f`) |
| Blur Intensity | 1 to 40 | 1 | integer | `background-blur = 20`, or `false` when off |
| Default when the config has no value | opacity 1.0, blur off, intensity 20 | | | |

### Icons

| Symbol | Where |
|---|---|
| `circle.lefthalf.filled` | Menu bar item (247). Half full, half empty: see-through. |

App icon: none. There is no `.icns` and no `CFBundleIconFile` in `Info.plist`. The app is
`LSUIElement`, so it has no Dock icon, but Finder, Login Items and the Accessibility list in System
Settings show the generic app icon. See Gaps.

## Components

There is one view, `SettingsView` (`main.swift`, 135 to 240). Its parts, top to bottom:

| Part | Lines | States |
|---|---|---|
| Header, "Ghostty & cmux" | 142 | Static |
| Permission banner | 144 to 160 | **Shown** when `AXIsProcessTrusted()` is false; **hidden** otherwise. Read once in `onAppear` (237), never polled. Its button calls `AXIsProcessTrustedWithOptions` with the prompt option, which opens System Settings. |
| Labelled slider, Opacity | 162 to 177 | **Default**: label left, live value right, slider below. **Dragging**: value updates every frame, file write debounced 120 ms, then each running Ghostty and cmux gets Cmd+Shift+, and reloads. **Disabled, loading**: none. **Error**: a failed write goes to `NSLog` only; the slider shows the new value anyway. |
| Toggle, Background Blur | 179 to 185 | **On** shows the Blur Intensity row and writes `background-blur = <n>`. **Off** hides the row and writes `background-blur = false`. |
| Labelled slider, Blur Intensity | 187 to 205 | Same as Opacity, with integer steps. **Hidden** while blur is off. |
| Divider | 207, 228 | |
| Toggle, Launch at Login | 209 to 226 | **On or off** registers or unregisters `SMAppService.mainApp`. **Error**: logged to `NSLog`, and the switch keeps the value the user chose even though registration failed. |
| Supporter button, "Support Ghostty Opacity…" | added with the supporter licence | Default system button. Says "Supporter Licence…" once a key is active. Opens the supporter window (ProKit's `ProActivationView`, its own look and Arabic support), the app's only window. |
| Quit button, "Quit Terminal Opacity" | 230 to 232 | Default system button. No keyboard shortcut. |

Hover and pressed states are whatever AppKit draws for `Slider`, `Toggle` and `Button`. The app
adds none of its own.

**Empty state**: when `~/.config/ghostty/config` is missing, the panel shows the defaults above, and
the first change creates the folder and file.

## Layout patterns

- **Window**: none. The whole app is one `MenuBarExtra` panel (`.window` style), 260 pt wide,
  height fitting its content. No Dock icon (`LSUIElement`).
- **Panel structure**: one leading-aligned `VStack`, header first, then controls, then the system
  section (Launch at Login, Quit) set apart by `Divider`s.
- **Rows**: label and value share an `HStack` with a `Spacer` between them, and the slider spans the
  full width underneath. Toggles are single rows using the system switch.
- **Sheets, menus, sidebars**: none.

## Copy rules

Tone: short, literal, calm. Controls are named for the setting they change; the one sentence of
explanation says what you get, not how it works.

Real strings in the app:

- Header: "Ghostty & cmux"
- Banner: "Accessibility permission needed" / "So changes can apply live in both apps without
  switching windows." / "Open System Settings"
- Controls: "Opacity", "Background Blur", "Blur Intensity", "Launch at Login"
- "Quit Terminal Opacity"
- Menu bar title (VoiceOver and the system's list of menu bar items): "Ghostty Opacity"

Rules:

- Controls use Title Case ("Background Blur"). Explanatory sentences use sentence case and end with
  a full stop.
- Say "Opacity" in the UI. Ghostty's key names (`background-opacity`, `background-blur`) belong in
  the README, never on screen.
- Name both apps when it matters ("both apps", "Ghostty & cmux"). Don't say "terminal" in one
  place and "Ghostty" in another for the same thing.
- Use one name for the app. Today there are three ("Ghostty Opacity", "Terminal Opacity",
  "Ghostty & cmux"); see Gaps.
- Avoid: "transparency" in the UI (the README uses it, the control says Opacity), "config",
  "reload", "keystroke".

### Arabic and RTL

There is no localisation today; every string is English and hard-coded. When it is localised:

- The layout already mirrors. It is a leading-aligned `VStack`, and label and value sit at opposite
  ends of an `HStack` with a `Spacer`, so in Arabic the label moves to the right and the value to
  the left with no code change.
- Sliders fill from the trailing edge in RTL. That is correct and needs no change.
- Format the opacity readout with `opacity.formatted(.percent.precision(.fractionLength(0)))`,
  not `"\(Int(opacity * 100))%"`. The formatter puts the percent sign where Arabic expects it and
  uses the locale's digits.
- Keep "Ghostty", "cmux" and the shortcut "⌘⇧," in Latin script and left to right inside Arabic
  sentences.
- Keep `.monospacedDigit()` on readouts. It works for Arabic-Indic digits too.

## Accessibility

- Readouts use `.monospacedDigit()`, so values don't shift while dragging.
- The permission banner uses text as well as colour, so it doesn't rely on yellow alone.
- The sliders have no accessible label. The "Opacity" and "Blur Intensity" texts are siblings,
  not labels, so VoiceOver reads only a percentage or a number. See Gaps.
- The app has no keyboard shortcuts of its own. Quit has no ⌘Q inside the panel.
- Motion: there is no animation, so Reduce Motion has nothing to turn off.
- The app asks for Accessibility permission only to post Cmd+Shift+, to the two terminals. The
  banner explains this in one sentence.

## Gaps

Each gap comes with a suggested fix. This branch changes no code.

1. **Three names for one app.** The bundle and the menu bar title say "Ghostty Opacity", the Quit
   button says "Quit Terminal Opacity" (230), and the header says "Ghostty & cmux" (142).
   *Fix*: pick one name. "Ghostty Opacity" matches the bundle, the README and the signing
   certificate, so the button becomes "Quit Ghostty Opacity". Keep "Ghostty & cmux" as the header,
   because it names what is being controlled rather than the app.
2. **No app icon.** Finder, Login Items and System Settings › Accessibility show a generic icon.
   That is where people look when they grant the permission.
   *Fix*: render `circle.lefthalf.filled` into an `.icns` in `build.sh` (Twin's `build.sh` already
   does this for its own symbol) and add `CFBundleIconFile` to `Info.plist`.
3. **Sliders are unlabelled for VoiceOver.**
   *Fix*: `Slider(value:in:) { Text("Opacity") }` with `.labelsHidden()`, or
   `.accessibilityLabel("Opacity")`. Same for Blur Intensity.
4. **The permission banner goes stale.** It is read in `onAppear` only, so granting access while the
   panel is open leaves the banner up until the panel is opened again.
   *Fix*: re-check on `NSApplication.didBecomeActiveNotification`, or poll every 2 s while the
   banner is visible.
5. **Launch at Login can show the wrong state.** If `register()` throws, the switch stays on.
   *Fix*: after the call, set `launchAtLogin = (SMAppService.mainApp.status == .enabled)`.
6. **Write failures are invisible.** A failed config write is logged and the UI carries on as if
   it worked.
   *Fix*: reuse the banner pattern (same 15% yellow, 6 pt radius) with "Couldn't save
   ~/.config/ghostty/config" until the next successful write.
7. **The labelled slider is written out twice** (162 to 177, 188 to 205).
   *Fix*: extract a `LabeledSlider(title:value:range:step:format:)` so the two rows can't drift apart.
8. **The blur row pops in and out with no animation**, and the panel jumps in height.
   *Fix*: `.animation(.default, value: config.blurEnabled)` on the stack. Use the system default
   curve, not a custom one: this app should move the way the menu bar does.
9. **The banner uses the deprecated `.cornerRadius(6)`** (159).
   *Fix*: `.background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))`. It looks
   the same.
10. **Hard-coded percent sign** in the opacity readout (166). *Fix*: see the RTL rules above.
