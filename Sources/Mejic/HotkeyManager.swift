import Carbon.HIToolbox
import Foundation

// File-scope function — required for a valid C function pointer (no captures allowed).
private func mejicHotKeyEventHandler(
    _ callRef: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event = event, let userData = userData else { return OSStatus(eventNotHandledErr) }
    var hkID = EventHotKeyID()
    GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hkID
    )
    Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue().handle(id: hkID.id)
    return noErr
}

final class HotkeyManager {
    static let shared = HotkeyManager()

    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var cmds: [UInt32: Command] = [:]
    private var handlerRef: EventHandlerRef?

    // "MJIC" as OSType (big-endian four-char code)
    private let signature: OSType = (77 << 24) | (74 << 16) | (73 << 8) | 67

    private init() {
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), mejicHotKeyEventHandler, 1, &spec, selfPtr, &handlerRef)
    }

    func register(commands: [Command]) {
        unregisterAll()
        for (i, cmd) in commands.enumerated() {
            guard cmd.enabled, let sc = cmd.shortcut else { continue }
            let slotID = UInt32(i + 1)
            let hkID = EventHotKeyID(signature: signature, id: slotID)
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(
                UInt32(sc.keyCode),
                UInt32(sc.modifiers),
                hkID,
                GetApplicationEventTarget(),
                OptionBits(0),
                &ref
            )
            if status == noErr, let ref = ref {
                refs[slotID] = ref
                cmds[slotID] = cmd
            }
        }
    }

    func handle(id: UInt32) {
        guard let cmd = cmds[id] else { return }
        // Dispatch to main so NSAppleScript runs on the correct thread.
        DispatchQueue.main.async { self.runOnFinderSelection(cmd.command) }
    }

    func runDirect(_ command: String) {
        let task = Process()
        task.launchPath = "/bin/bash"
        task.arguments = ["-c", command]
        task.environment = ProcessInfo.processInfo.environment
        try? task.run()
    }

    // MARK: - Private

    private func unregisterAll() {
        refs.values.forEach { UnregisterEventHotKey($0) }
        refs.removeAll()
        cmds.removeAll()
    }

    private func runOnFinderSelection(_ command: String) {
        let src = """
            tell application "Finder"
                set sel to selection as alias list
                set out to {}
                repeat with f in sel
                    set end of out to POSIX path of f
                end repeat
                return out
            end tell
        """
        var errDict: NSDictionary?
        guard let result = NSAppleScript(source: src)?.executeAndReturnError(&errDict),
              result.numberOfItems > 0
        else { return }

        for i in 1...result.numberOfItems {
            guard let path = result.atIndex(i)?.stringValue else { continue }
            let task = Process()
            task.launchPath = "/bin/bash"
            var env = ProcessInfo.processInfo.environment
            env["MEJIC_FILE"] = path
            task.environment = env
            // {file} resolves to $MEJIC_FILE — path is never shell-interpolated.
            task.arguments = ["-c", command.replacingOccurrences(of: "{file}", with: "\"$MEJIC_FILE\"")]
            try? task.run()
        }
    }
}
