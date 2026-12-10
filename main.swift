import SwiftUI
import AppKit
import ServiceManagement

// Both Ghostty and cmux (which embeds the Ghostty terminal engine) read
// the same ~/.config/ghostty/config file and share the same "Reload
// Configuration" keybind (Cmd+Shift+,), so one write + one nudge per app
// keeps both in sync.
let terminalBundleIDs = [
    "com.mitchellh.ghostty",
    "com.cmuxterm.app",
]

let configPath: URL = FileManager.default
    .homeDirectoryForCurrentUser
    .appendingPathComponent(".config/ghostty/config")

/// The one name the app uses for itself, on screen and in the menu bar.
let appName = "Ghostty Opacity"

/// The small window that holds the supporter licence (ProKit's activation screen).
let supporterWindowID = "supporter"

/// True when Homebrew's `brew services` started the app. launchd then starts
/// it at every login (and after upgrades), so the in-app switch steps aside.
/// The job label is "sh.brew.<formula>" (Homebrew 7) or "homebrew.mxcl.<formula>" (older).
let startedByBrewServices: Bool = {
    let label = ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"] ?? ""
    return label.hasPrefix("sh.brew.") || label.hasPrefix("homebrew.mxcl.")
}()

final class GhosttyConfig: ObservableObject {
    @Published var opacity: Double = 1.0
    @Published var blurEnabled: Bool = false
    @Published var blurIntensity: Double = 20
    /// True while the last attempt to write the config failed.
    @Published var saveFailed = false

    private var saveWorkItem: DispatchWorkItem?

    init() {
        load()
    }

    func load() {
        guard let text = try? String(contentsOf: configPath, encoding: .utf8) else { return }

        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#") else { continue }
            guard let eq = line.firstIndex(of: "=") else { continue }

            let key = line[line.startIndex..<eq].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)

            switch key {
            case "background-opacity":
                if let v = Double(value) { opacity = v }
            case "background-blur":
                switch value {
                case "false":
                    blurEnabled = false
                case "true":
                    blurEnabled = true
                default:
                    if let n = Double(value) {
                        blurEnabled = n > 0
                        if n > 0 { blurIntensity = n }
                    }
                }
            default:
                break
            }
        }
    }

    /// Debounced save, for slider drags that fire many rapid updates.
    func scheduleSave() {
        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.save() }
        saveWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: item)
    }

    func save() {
        var lines: [String]
        if let text = try? String(contentsOf: configPath, encoding: .utf8) {
            lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        } else {
            lines = []
        }

        let opacityLine = "background-opacity = \(String(format: "%.2f", opacity))"
        let blurLine = "background-blur = \(blurEnabled ? String(Int(blurIntensity)) : "false")"

        var sawOpacity = false
        var sawBlur = false

        for i in lines.indices {
            let trimmed = lines[i].trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("background-opacity") && !sawOpacity {
                lines[i] = opacityLine
                sawOpacity = true
            } else if trimmed.hasPrefix("background-blur") && !sawBlur {
                lines[i] = blurLine
                sawBlur = true
            }
        }
        if !sawOpacity { lines.append(opacityLine) }
        if !sawBlur { lines.append(blurLine) }

        do {
            try FileManager.default.createDirectory(
                at: configPath.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try lines.joined(separator: "\n").write(to: configPath, atomically: true, encoding: .utf8)
        } catch {
            NSLog("ghostty-opacity: failed to write config: \(error)")
            saveFailed = true
            return
        }
        saveFailed = false

        reloadGhostty()
    }

    /// Sends the shared "Reload Configuration" keybind (Cmd+Shift+,)
    /// directly to each running terminal process, without stealing focus.
    private func reloadGhostty() {
        guard let source = CGEventSource(stateID: .hidSystemState) else { return }

        for bundleID in terminalBundleIDs {
            for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
                let pid = app.processIdentifier

                let commaKeyCode: CGKeyCode = 0x2B // kVK_ANSI_Comma
                guard
                    let keyDown = CGEvent(keyboardEventSource: source, virtualKey: commaKeyCode, keyDown: true),
                    let keyUp = CGEvent(keyboardEventSource: source, virtualKey: commaKeyCode, keyDown: false)
                else { continue }

                keyDown.flags = [.maskCommand, .maskShift]
                keyUp.flags = [.maskCommand, .maskShift]

                keyDown.postToPid(pid)
                keyUp.postToPid(pid)
            }
        }
    }
}

/// A tinted note at the top of the panel, used for anything that needs the user.
struct Banner<Actions: View>: View {
    let title: String
    let message: String
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption).bold()
            Text(message)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            actions
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
    }
}

extension Banner where Actions == EmptyView {
    init(title: String, message: String) {
        self.init(title: title, message: message) { EmptyView() }
    }
}

/// A slider with its name on the left and its live value on the right.
/// VoiceOver reads it as one control: "Opacity, 72%, slider".
struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            // The slider below carries the same name and value for VoiceOver.
            .accessibilityHidden(true)

            Slider(value: $value, in: range)
                .accessibilityLabel(title)
                .accessibilityValue(format(value))
        }
    }
}

/// A setting that is on or off: name on the left, system switch on the right,
/// lined up with the slider values above it. VoiceOver reads it as one
/// control: "Background Blur, on, switch".
struct SwitchRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .accessibilityHidden(true)
            Spacer()
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .accessibilityLabel(title)
        }
    }
}

struct SettingsView: View {
    @ObservedObject var config: GhosttyConfig
    /// A supporter licence is active on this Mac. It unlocks nothing; it only changes a label.
    var isSupporter = false
    @Environment(\.openWindow) private var openWindow
    @State private var launchAtLogin = (SMAppService.mainApp.status == .enabled)
    @State private var accessibilityGranted = AXIsProcessTrusted()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(appName)
                    .font(.headline)
                Text("Applies to Ghostty and cmux.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            if !accessibilityGranted {
                Banner(
                    title: "Accessibility permission needed",
                    message: "So changes can apply live in both apps without switching windows."
                ) {
                    Button("Open System Settings") {
                        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
                        _ = AXIsProcessTrustedWithOptions(opts)
                    }
                    .font(.caption)
                }
                .task {
                    // Notice the grant while the panel is open, not only on the next open.
                    while !Task.isCancelled && !AXIsProcessTrusted() {
                        try? await Task.sleep(for: .seconds(2))
                    }
                    if !Task.isCancelled { accessibilityGranted = true }
                }
            }

            if config.saveFailed {
                Banner(
                    title: "Couldn't save changes",
                    message: "Check that ~/.config/ghostty/config can be written."
                )
            }

            LabeledSlider(
                title: "Opacity",
                value: Binding(
                    get: { config.opacity },
                    set: { config.opacity = $0; config.scheduleSave() }
                ),
                range: 0.15...1.0,
                format: { $0.formatted(.percent.precision(.fractionLength(0))) }
            )

            SwitchRow(
                title: "Background Blur",
                isOn: Binding(
                    get: { config.blurEnabled },
                    set: { config.blurEnabled = $0; config.save() }
                )
            )

            if config.blurEnabled {
                LabeledSlider(
                    title: "Blur Intensity",
                    value: Binding(
                        get: { config.blurIntensity },
                        // Whole numbers only. Rounding here rather than using a
                        // stepped slider avoids a row of 40 tick marks.
                        set: { config.blurIntensity = $0.rounded(); config.scheduleSave() }
                    ),
                    range: 1...40,
                    format: { Int($0).formatted() }
                )
            }

            Divider()

            if startedByBrewServices {
                HStack {
                    Text("Launch at Login")
                    Spacer()
                    Text("brew services")
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            } else {
                SwitchRow(
                    title: "Launch at Login",
                    isOn: Binding(
                        get: { launchAtLogin },
                        set: { newValue in
                            do {
                                if newValue {
                                    try SMAppService.mainApp.register()
                                } else {
                                    try SMAppService.mainApp.unregister()
                                }
                            } catch {
                                NSLog("ghostty-opacity: login item error: \(error)")
                            }
                            // Show what actually happened, not what was asked for.
                            launchAtLogin = (SMAppService.mainApp.status == .enabled)
                        }
                    )
                )
            }

            Divider()

            Button(isSupporter ? "Supporter Licence…" : "Support \(appName)…") {
                openWindow(id: supporterWindowID)
                // A menu bar app isn't frontmost, so bring the new window forward.
                if #available(macOS 14.0, *) {
                    NSApp.activate()
                } else {
                    NSApp.activate(ignoringOtherApps: true)
                }
            }

            Button("Quit \(appName)") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 260)
        .onAppear {
            accessibilityGranted = AXIsProcessTrusted()
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }
}

@main
struct GhosttyOpacityApp: App {
    @StateObject private var config = GhosttyConfig()
    /// Reads a stored supporter key from the Keychain. No network until the window opens.
    @StateObject private var pro = Pro(config: .ghosttyOpacity)

    init() {
        // One copy at a time. If another is already running (say a Homebrew
        // install and a hand-built one both start at login), this one leaves.
        if let id = Bundle.main.bundleIdentifier,
           NSRunningApplication.runningApplications(withBundleIdentifier: id)
               .contains(where: { $0.processIdentifier != getpid() }) {
            exit(0)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            SettingsView(config: config, isSupporter: pro.isActive)
        } label: {
            // Without the explicit label, VoiceOver reads the symbol's
            // file name ("circle.lefthalf.filled") for the menu bar item.
            Image(systemName: "circle.lefthalf.filled")
                .accessibilityLabel(appName)
        }
        .menuBarExtraStyle(.window)

        // Opened from the panel only. Nothing in the app is locked: a key just says thanks.
        Window("\(appName) Supporter", id: supporterWindowID) {
            ProActivationView(pro: pro)
        }
        .windowResizability(.contentSize)
    }
}
