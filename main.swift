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

final class GhosttyConfig: ObservableObject {
    @Published var opacity: Double = 1.0
    @Published var blurEnabled: Bool = false
    @Published var blurIntensity: Double = 20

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
            NSLog("GhosttyOpacity: failed to write config: \(error)")
            return
        }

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

struct SettingsView: View {
    @ObservedObject var config: GhosttyConfig
    @State private var launchAtLogin = (SMAppService.mainApp.status == .enabled)
    @State private var accessibilityGranted = AXIsProcessTrusted()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ghostty & cmux").font(.headline)

            if !accessibilityGranted {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Accessibility permission needed")
                        .font(.caption).bold()
                    Text("So changes can apply live in both apps without switching windows.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Button("Open System Settings") {
                        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
                        _ = AXIsProcessTrustedWithOptions(opts)
                    }
                    .font(.caption)
                }
                .padding(8)
                .background(Color.yellow.opacity(0.15))
                .cornerRadius(6)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Opacity")
                    Spacer()
                    Text("\(Int(config.opacity * 100))%")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(
                    value: Binding(
                        get: { config.opacity },
                        set: { config.opacity = $0; config.scheduleSave() }
                    ),
                    in: 0.15...1.0
                )
            }

            Toggle(
                "Background Blur",
                isOn: Binding(
                    get: { config.blurEnabled },
                    set: { config.blurEnabled = $0; config.save() }
                )
            )

            if config.blurEnabled {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Blur Intensity")
                        Spacer()
                        Text("\(Int(config.blurIntensity))")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { config.blurIntensity },
                            set: { config.blurIntensity = $0; config.scheduleSave() }
                        ),
                        in: 1...40,
                        step: 1
                    )
                }
            }

            Divider()

            Toggle(
                "Launch at Login",
                isOn: Binding(
                    get: { launchAtLogin },
                    set: { newValue in
                        launchAtLogin = newValue
                        do {
                            if newValue {
                                try SMAppService.mainApp.register()
                            } else {
                                try SMAppService.mainApp.unregister()
                            }
                        } catch {
                            NSLog("GhosttyOpacity: login item error: \(error)")
                        }
                    }
                )
            )

            Divider()

            Button("Quit Terminal Opacity") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(16)
        .frame(width: 260)
        .onAppear {
            accessibilityGranted = AXIsProcessTrusted()
        }
    }
}

@main
struct GhosttyOpacityApp: App {
    @StateObject private var config = GhosttyConfig()

    var body: some Scene {
        MenuBarExtra("Ghostty Opacity", systemImage: "circle.lefthalf.filled") {
            SettingsView(config: config)
        }
        .menuBarExtraStyle(.window)
    }
}
