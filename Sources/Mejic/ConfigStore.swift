import Foundation
import Yams

struct Shortcut: Codable, Equatable {
    var keyCode: Int
    var modifiers: Int    // Carbon modifier flags: cmd=256, shift=512, opt=2048, ctrl=4096
    var keyDisplay: String

    var display: String {
        var s = ""
        if modifiers & (1 << 12) != 0 { s += "⌃" }
        if modifiers & (1 << 11) != 0 { s += "⌥" }
        if modifiers & (1 << 9)  != 0 { s += "⇧" }
        if modifiers & (1 << 8)  != 0 { s += "⌘" }
        return s + keyDisplay
    }
}

struct Command: Identifiable, Codable {
    var id: UUID = UUID()
    var label: String
    var command: String
    var enabled: Bool
    var shortcut: Shortcut? = nil

    enum CodingKeys: String, CodingKey {
        case label, command, enabled, shortcut
    }

    init(label: String, command: String, enabled: Bool, shortcut: Shortcut? = nil) {
        self.label = label; self.command = command; self.enabled = enabled; self.shortcut = shortcut
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label    = try c.decode(String.self,              forKey: .label)
        command  = try c.decode(String.self,              forKey: .command)
        enabled  = try c.decode(Bool.self,                forKey: .enabled)
        shortcut = try c.decodeIfPresent(Shortcut.self,   forKey: .shortcut)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(label,   forKey: .label)
        try c.encode(command, forKey: .command)
        try c.encode(enabled, forKey: .enabled)
        try c.encodeIfPresent(shortcut, forKey: .shortcut)
    }
}

final class ConfigStore: ObservableObject {
    static let shared = ConfigStore()

    @Published var commands: [Command] = []

    private let configDir: URL
    private let configURL: URL

    private init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        configDir = home.appendingPathComponent(".config/mejic")
        configURL = configDir.appendingPathComponent("commands.yaml")
        load()
    }

    func installDefaultConfigIfNeeded() {
        guard !FileManager.default.fileExists(atPath: configURL.path) else { return }
        commands = [
            Command(label: "Copy Path",       command: "echo {file} | pbcopy",                            enabled: true),
            Command(label: "Open in VS Code",  command: "open -a 'Visual Studio Code' {file}",            enabled: true),
            Command(label: "Make Executable",  command: "chmod +x {file}",                                enabled: true),
            Command(label: "Compress Video",   command: "ffmpeg -i {file} -crf 28 {file}_compressed.mp4", enabled: true),
        ]
        save()
    }

    func load() {
        try? FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
        guard let yaml = try? String(contentsOf: configURL, encoding: .utf8) else { return }
        let decoder = YAMLDecoder()
        commands = (try? decoder.decode([Command].self, from: yaml)) ?? []
        HotkeyManager.shared.register(commands: commands)
    }

    func save() {
        let encoder = YAMLEncoder()
        guard let yaml = try? encoder.encode(commands) else { return }
        try? yaml.write(to: configURL, atomically: true, encoding: .utf8)
        WorkflowWriter.shared.regenerate(commands: commands)
        HotkeyManager.shared.register(commands: commands)
    }
}
