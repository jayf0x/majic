import Foundation
import Yams

struct Command: Identifiable, Codable {
    var id: UUID = UUID()
    var label: String
    var command: String
    var enabled: Bool

    enum CodingKeys: String, CodingKey {
        case label, command, enabled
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
            Command(label: "Copy Path",      command: "echo {file} | pbcopy",                           enabled: true),
            Command(label: "Open in VS Code", command: "open -a 'Visual Studio Code' {file}",           enabled: true),
            Command(label: "Make Executable", command: "chmod +x {file}",                               enabled: true),
            Command(label: "Compress Video",  command: "ffmpeg -i {file} -crf 28 {file}_compressed.mp4", enabled: true),
        ]
        save()
    }

    func load() {
        try? FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
        guard let yaml = try? String(contentsOf: configURL, encoding: .utf8) else { return }
        let decoder = YAMLDecoder()
        commands = (try? decoder.decode([Command].self, from: yaml)) ?? []
    }

    func save() {
        let encoder = YAMLEncoder()
        guard let yaml = try? encoder.encode(commands) else { return }
        try? yaml.write(to: configURL, atomically: true, encoding: .utf8)
        WorkflowWriter.shared.regenerate(commands: commands)
    }
}
