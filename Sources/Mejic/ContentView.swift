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
        .frame(width: 580, height: 440)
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
            Text("Label").frame(width: 140, alignment: .leading).font(.caption).foregroundColor(.secondary)
            Text("Command  ({file} = selected path)").font(.caption).foregroundColor(.secondary)
            Spacer()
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
                .frame(width: 140)

            TextField("command", text: $cmd.command)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))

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
