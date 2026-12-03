import AppKit
import SwiftUI

/// MenuTrek ▸ Settings. Working UI: native form, system styles only.
struct SettingsView: View {
    @ObservedObject var controller: AppController
    @AppStorage("showUnavailable") private var showUnavailable = true
    @AppStorage("includeAppleMenu") private var includeAppleMenu = false
    @AppStorage(UsageStore.rememberKey) private var rememberCommands = true
    @State private var historyCleared = false
    @State private var loginProblem: String?

    var body: some View {
        Form {
            Section("Shortcut") {
                LabeledContent("Open the palette") {
                    ShortcutRecorder(controller: controller)
                }
                if let problem = controller.shortcutProblem {
                    Label(problem, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                }
                if controller.shortcut != .standard {
                    Button("Use \(Shortcut.standard.display)") { controller.setShortcut(.standard) }
                }
            }
            Section {
                Toggle("Show unavailable commands", isOn: $showUnavailable)
                Toggle("Include the Apple menu", isOn: $includeAppleMenu)
            } header: {
                Text("Commands")
            } footer: {
                Text("Unavailable commands are listed dimmed and can't be run. The Apple menu holds About This Mac, Sleep, Restart and Shut Down.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Toggle("Remember the commands I use", isOn: $rememberCommands)
                Button(historyCleared ? "History Cleared" : "Clear History") {
                    UsageStore.shared.clear()
                    historyCleared = true
                }
                .disabled(historyCleared)
            } header: {
                Text("History")
            } footer: {
                Text("Commands you run often or recently are listed first. MenuTrek keeps a scrambled code for each command, not its name, with how often and when you last ran it, on this Mac only.")
                    .foregroundStyle(.secondary)
            }
            Section("General") {
                Toggle("Open at login", isOn: Binding(
                    get: { controller.opensAtLogin },
                    set: { loginProblem = controller.setOpensAtLogin($0) }))
                if let loginProblem {
                    Label(loginProblem, systemImage: "exclamationmark.triangle").foregroundStyle(.secondary)
                }
                LabeledContent("Accessibility") {
                    if controller.trusted {
                        Label("Allowed", systemImage: "checkmark")
                    } else {
                        HStack {
                            Label("Not allowed", systemImage: "lock.shield")
                            Button("Open Settings…") { controller.openAccessibilitySettings() }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Click, then press the new key combination. Escape cancels.
struct ShortcutRecorder: View {
    @ObservedObject var controller: AppController
    @State private var recording = false
    @State private var monitor: Any?
    @State private var hint: String?

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Button(recording ? "Type a shortcut…" : controller.shortcut.display) {
                recording ? stop() : start()
            }
            .frame(minWidth: 140)
            .accessibilityHint("Click, then press the new key combination. Escape cancels.")
            if let hint {
                Text(hint).font(.caption).foregroundStyle(.secondary)
            }
        }
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        hint = "Press the new shortcut. Escape cancels."
        controller.pauseShortcut()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 {                               // Escape
                stop()
                return nil
            }
            switch Shortcut.from(event: event) {
            case .success(let s):
                controller.setShortcut(s)
                stop(reRegister: false)
            case .failure(let refusal):
                hint = refusal.message                             // keep listening for another try
                NSSound.beep()
            }
            return nil
        }
    }

    private func stop(reRegister: Bool = true) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording && reRegister { controller.registerShortcut() }
        recording = false
        hint = nil
    }
}
