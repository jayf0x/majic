import Foundation

final class WorkflowWriter {
    static let shared = WorkflowWriter()

    private let servicesDir: URL
    private let prefix = "Mejic \u{2014} "  // em-dash

    private init() {
        servicesDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Services")
    }

    func regenerate(commands: [Command]) {
        removeExistingWorkflows()
        let fm = FileManager.default
        try? fm.createDirectory(at: servicesDir, withIntermediateDirectories: true)
        for cmd in commands where cmd.enabled && !cmd.label.isEmpty {
            install(cmd)
        }
        refreshServicesMenu()
    }

    // MARK: - Private

    private func removeExistingWorkflows() {
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: servicesDir.path) else { return }
        for item in items where item.hasPrefix(prefix) && item.hasSuffix(".workflow") {
            try? FileManager.default.removeItem(at: servicesDir.appendingPathComponent(item))
        }
    }

    private func install(_ cmd: Command) {
        let safeName = cmd.label
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        let workflowName = "\(prefix)\(safeName)"
        let contentsURL = servicesDir
            .appendingPathComponent("\(workflowName).workflow")
            .appendingPathComponent("Contents")

        try? FileManager.default.createDirectory(at: contentsURL, withIntermediateDirectories: true)

        let script = buildScript(from: cmd.command)
        try? makeInfoPlist(serviceName: workflowName)
            .write(to: contentsURL.appendingPathComponent("Info.plist"),
                   atomically: true, encoding: .utf8)
        try? makeWorkflow(script: script)
            .write(to: contentsURL.appendingPathComponent("document.wflow"),
                   atomically: true, encoding: .utf8)
    }

    private func buildScript(from command: String) -> String {
        // {file} is replaced with "${f}" so paths with spaces work correctly.
        // Note: avoid single-quoting around {file} in your commands — use double-quotes.
        let body = command.replacingOccurrences(of: "{file}", with: "\"${f}\"")
        return "for f in \"$@\"\ndo\n    \(body)\ndone"
    }

    // Only & < > need escaping inside XML element text (not attribute values).
    private func xmlEscape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
         .replacingOccurrences(of: "<", with: "&lt;")
         .replacingOccurrences(of: ">", with: "&gt;")
    }

    private func makeInfoPlist(serviceName: String) -> String {
        let name = xmlEscape(serviceName)
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>NSServices</key>
            <array>
                <dict>
                    <key>NSMenuItem</key>
                    <dict>
                        <key>default</key>
                        <string>\(name)</string>
                    </dict>
                    <key>NSMessage</key>
                    <string>runWorkflowAsService</string>
                    <key>NSSendFileTypes</key>
                    <array>
                        <string>public.item</string>
                    </array>
                </dict>
            </array>
        </dict>
        </plist>
        """
    }

    private func makeWorkflow(script: String) -> String {
        let uuid1 = UUID().uuidString
        let uuid2 = UUID().uuidString
        let uuid3 = UUID().uuidString
        let escaped = xmlEscape(script)
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>AMApplicationBuild</key>
            <string>521.1</string>
            <key>AMApplicationVersion</key>
            <string>2.10</string>
            <key>AMDocumentVersion</key>
            <string>2</string>
            <key>actions</key>
            <array>
                <dict>
                    <key>action</key>
                    <dict>
                        <key>AMAccepts</key>
                        <dict>
                            <key>Container</key>
                            <string>List</string>
                            <key>Optional</key>
                            <true/>
                            <key>Types</key>
                            <array>
                                <string>com.apple.cocoa.path</string>
                            </array>
                        </dict>
                        <key>AMActionVersion</key>
                        <string>2.0.3</string>
                        <key>AMApplication</key>
                        <array>
                            <string>Finder</string>
                        </array>
                        <key>AMParameterProperties</key>
                        <dict>
                            <key>COMMAND_STRING</key>
                            <dict/>
                            <key>CheckedForUserDefaultShell</key>
                            <dict/>
                            <key>inputMethod</key>
                            <dict/>
                            <key>shell</key>
                            <dict/>
                            <key>source</key>
                            <dict/>
                        </dict>
                        <key>AMProvides</key>
                        <dict>
                            <key>Container</key>
                            <string>List</string>
                            <key>Types</key>
                            <array>
                                <string>com.apple.cocoa.path</string>
                            </array>
                        </dict>
                        <key>ActionBundlePath</key>
                        <string>/System/Library/Automator/Run Shell Script.action</string>
                        <key>ActionName</key>
                        <string>Run Shell Script</string>
                        <key>ActionParameters</key>
                        <dict>
                            <key>COMMAND_STRING</key>
                            <string>\(escaped)</string>
                            <key>CheckedForUserDefaultShell</key>
                            <true/>
                            <key>inputMethod</key>
                            <integer>1</integer>
                            <key>shell</key>
                            <string>/bin/bash</string>
                            <key>source</key>
                            <string></string>
                        </dict>
                        <key>BundleIdentifier</key>
                        <string>com.apple.automator.runshellscript</string>
                        <key>CFBundleVersion</key>
                        <string>2.0.3</string>
                        <key>CanShowSelectedItemsWhenRun</key>
                        <false/>
                        <key>CanShowWhenRun</key>
                        <true/>
                        <key>Category</key>
                        <array>
                            <string>AMCategoryUtilities</string>
                        </array>
                        <key>Class Name</key>
                        <string>RunShellScriptAction</string>
                        <key>InputUUID</key>
                        <string>\(uuid1)</string>
                        <key>Keywords</key>
                        <array>
                            <string>Shell</string>
                            <string>Script</string>
                            <string>Command</string>
                            <string>Run</string>
                            <string>Unix</string>
                        </array>
                        <key>OutputUUID</key>
                        <string>\(uuid2)</string>
                        <key>UUID</key>
                        <string>\(uuid3)</string>
                        <key>UnlocalizedApplications</key>
                        <array>
                            <string>Finder</string>
                        </array>
                        <key>arguments</key>
                        <dict>
                            <key>0</key>
                            <dict>
                                <key>default value</key>
                                <integer>0</integer>
                                <key>name</key>
                                <string>inputMethod</string>
                                <key>required</key>
                                <string>0</string>
                                <key>type</key>
                                <string>0</string>
                                <key>uuid</key>
                                <string>0</string>
                            </dict>
                            <key>1</key>
                            <dict>
                                <key>default value</key>
                                <string>/bin/sh</string>
                                <key>name</key>
                                <string>shell</string>
                                <key>required</key>
                                <string>0</string>
                                <key>type</key>
                                <string>0</string>
                                <key>uuid</key>
                                <string>1</string>
                            </dict>
                        </dict>
                        <key>isViewVisible</key>
                        <integer>1</integer>
                        <key>location</key>
                        <string>309.000000:253.000000</string>
                        <key>nibPath</key>
                        <string>/System/Library/Automator/Run Shell Script.action/Contents/Resources/English.lproj/main.nib</string>
                    </dict>
                    <key>isViewVisible</key>
                    <integer>1</integer>
                </dict>
            </array>
            <key>connectors</key>
            <dict/>
            <key>workflowMetaData</key>
            <dict>
                <key>applicationBundleIDsByPath</key>
                <dict/>
                <key>applicationPaths</key>
                <array/>
                <key>inputTypeIdentifier</key>
                <string>com.apple.Automator.fileSystemObject</string>
                <key>outputTypeIdentifier</key>
                <string>com.apple.Automator.nothing</string>
                <key>presentationMode</key>
                <integer>11</integer>
                <key>processesInput</key>
                <integer>0</integer>
                <key>serviceInputTypeIdentifier</key>
                <string>com.apple.Automator.fileSystemObject</string>
                <key>serviceOutputTypeIdentifier</key>
                <string>com.apple.Automator.nothing</string>
                <key>serviceProcessesInput</key>
                <integer>0</integer>
                <key>systemImageName</key>
                <string>NSActionTemplate</string>
                <key>useAutomaticInputType</key>
                <integer>0</integer>
                <key>workflowTypeIdentifier</key>
                <string>com.apple.Automator.servicesMenu</string>
            </dict>
        </dict>
        </plist>
        """
    }

    private func refreshServicesMenu() {
        let task = Process()
        task.launchPath = "/System/Library/CoreServices/pbs"
        task.arguments = ["-update"]
        try? task.run()
    }
}
