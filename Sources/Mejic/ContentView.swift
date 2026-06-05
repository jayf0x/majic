import Carbon.HIToolbox
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ConfigStore

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            commandList
            Divider()
            footer
        }
        .frame(width: 700, height: 460)
    }

    // MARK: - Subviews

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "terminal.fill")
                .foregroundColor(.secondary)
            Text("Mejic")
                .font(.headline)
            Spacer()
            Text("Services update on Save")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var commandList: some View {
        ScrollView {
            VStack(spacing: 0) {
                columnHeaders
                Divider()
                ForEach($store.commands) { $cmd in
                    CommandRow(cmd: $cmd) {
                        store.commands.removeAll { $0.id == cmd.id }
                    }
                    Divider().padding(.leading, 12)
                }
            }
        }
    }

    private var columnHeaders: some View {
        HStack(spacing: 8) {
            Text("On").frame(width: 28).font(.caption).foregroundColor(.secondary)
            Text("Label").frame(width: 130, alignment: .leading).font(.caption).foregroundColor(.secondary)
            Text("Command  ({file} = selected path)").font(.caption).foregroundColor(.secondary)
            Spacer()
            Text("Shortcut").frame(width: 100, alignment: .center).font(.caption).foregroundColor(.secondary)
            Text("").frame(width: 24)
            Text("").frame(width: 24)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }

    private var footer: some View {
        HStack {
            Button {
                store.commands.append(Command(label: "New Command", command: "", enabled: true))
            } label: {
                Label("Add", systemImage: "plus")
            }
            Spacer()
            Button("Save") {
                store.save()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return, modifiers: .command)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - CommandRow

private struct CommandRow: View {
    @Binding var cmd: Command
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Toggle("", isOn: $cmd.enabled)
                .toggleStyle(.checkbox)
                .labelsHidden()
                .frame(width: 28)

            TextField("Label", text: $cmd.label)
                .textFieldStyle(.roundedBorder)
                .frame(width: 130)

            TextField("command", text: $cmd.command)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))

            ShortcutField(shortcut: $cmd.shortcut)
                .frame(width: 100)

            Button {
                HotkeyManager.shared.runDirect(cmd.command)
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .frame(width: 24)
            .disabled(cmd.command.contains("{file}"))
            .help(cmd.command.contains("{file}") ? "Select a file in Finder first — use the shortcut key instead" : "Run command")

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .frame(width: 24)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

// MARK: - ShortcutField

private struct ShortcutField: View {
    @Binding var shortcut: Shortcut?
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 2) {
            Button { recording ? stopRecording() : startRecording() } label: {
                Text(label)
                    .font(.system(size: 11, design: .monospaced))
                    .lineLimit(1)
                    .frame(minWidth: 58)
            }
            .buttonStyle(.bordered)
            .foregroundColor(recording ? .accentColor : .primary)

            if shortcut != nil {
                Button { shortcut = nil } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9))
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
        }
        .onDisappear { stopRecording() }
    }

    private var label: String {
        if recording { return "…" }
        return shortcut.map(\.display) ?? "⊕ Record"
    }

    private func startRecording() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard self.recording else { return event }

            if event.keyCode == UInt16(kVK_Escape) {
                self.stopRecording()
                return nil
            }
            if event.keyCode == UInt16(kVK_Delete) {
                self.shortcut = nil
                self.stopRecording()
                return nil
            }

            var mods = 0
            if event.modifierFlags.contains(.command) { mods |= 1 << 8  }
            if event.modifierFlags.contains(.shift)   { mods |= 1 << 9  }
            if event.modifierFlags.contains(.option)  { mods |= 1 << 11 }
            if event.modifierFlags.contains(.control) { mods |= 1 << 12 }
            guard mods != 0 else { return nil }

            self.shortcut = Shortcut(
                keyCode: Int(event.keyCode),
                modifiers: mods,
                keyDisplay: Self.keyLabel(event)
            )
            self.stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        recording = false
        if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
    }

    private static func keyLabel(_ event: NSEvent) -> String {
        switch Int(event.keyCode) {
        case kVK_F1:         return "F1"
        case kVK_F2:         return "F2"
        case kVK_F3:         return "F3"
        case kVK_F4:         return "F4"
        case kVK_F5:         return "F5"
        case kVK_F6:         return "F6"
        case kVK_F7:         return "F7"
        case kVK_F8:         return "F8"
        case kVK_F9:         return "F9"
        case kVK_F10:        return "F10"
        case kVK_F11:        return "F11"
        case kVK_F12:        return "F12"
        case kVK_Return:     return "↩"
        case kVK_Tab:        return "⇥"
        case kVK_Space:      return "Space"
        case kVK_UpArrow:    return "↑"
        case kVK_DownArrow:  return "↓"
        case kVK_LeftArrow:  return "←"
        case kVK_RightArrow: return "→"
        default:
            return (event.charactersIgnoringModifiers ?? "?").uppercased()
        }
    }
}
