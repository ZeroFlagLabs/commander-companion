import Foundation
import Darwin

struct AgentRecord: Equatable {
    let pid: Int32
    let started: String
    let command: String
}

enum AgentControl {
    static let label = "com.zeroflaglabs.commandercompanion.agent"
    static let home = FileManager.default.homeDirectoryForCurrentUser
    static let root = home.appendingPathComponent("Library/Application Support/ZeroFlagLabs/CommanderCompanion")
    static let log = root.appendingPathComponent("terminal.log")
    static let fifo = root.appendingPathComponent("terminal.input")
    static let job = root.appendingPathComponent(label + ".plist")
    static let loginJob = home.appendingPathComponent("Library/LaunchAgents/" + label + ".plist")
    static let loginUI = home.appendingPathComponent("Library/LaunchAgents/com.zeroflaglabs.commandercompanion.ui.plist")
    static let domain = "gui/\(getuid())"
    static var target: String { "\(domain)/\(label)" }

    struct Result { let code: Int32; let text: String }
    static func run(_ exe: String, _ args: [String]) throws -> Result {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: exe)
        p.arguments = args
        p.standardOutput = pipe; p.standardError = pipe
        try p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return Result(code: p.terminationStatus, text: String(decoding: data, as: UTF8.self))
    }
    static func isRemote(_ command: String) -> Bool {
        // Match the node entry point, not the npm parent, editor, shell, or helper.
        let pattern = #"^(?:\S*/)?node\s+\S*/(?:desktop-commander|desktop-commander-mcp/(?:dist/)?index\.js)\s+remote(?:\s*)$"#
        return command.range(of: pattern, options: .regularExpression) != nil
    }
    static func agents() throws -> [AgentRecord] {
        let r = try run("/bin/ps", ["-xww", "-U", NSUserName(), "-o", "pid=,lstart=,command="])
        guard r.code == 0 else { throw error("Unable to check running processes.") }
        let regex = try NSRegularExpression(pattern: #"^\s*(\d+)\s+(\w{3}\s+(?:\w{3}\s+\d+|\d+\s+\w{3})\s+\d\d:\d\d:\d\d\s+\d{4})\s+(.+)$"#)
        return r.text.split(separator: "\n").compactMap { line in
            let s = String(line), ns = s as NSString
            guard let match = regex.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)),
                  let pid = Int32(ns.substring(with: match.range(at: 1))) else { return nil }
            let command = ns.substring(with: match.range(at: 3))
            guard isRemote(command) else { return nil }
            return AgentRecord(pid: pid, started: ns.substring(with: match.range(at: 2)), command: command)
        }
    }
    static func error(_ text: String) -> NSError { NSError(domain: "Commander Companion", code: 1, userInfo: [NSLocalizedDescriptionKey: text]) }
    static func loaded() -> Bool { (try? run("/bin/launchctl", ["print", target]).code) == 0 }
    static var startup: Bool { FileManager.default.fileExists(atPath: loginJob.path) }
    static func prepare() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        guard let resource = Bundle.main.url(forResource: "agent", withExtension: "sh") else { throw error("Embedded launcher missing.") }
        let runner = root.appendingPathComponent("agent.sh")
        try Data(contentsOf: resource).write(to: runner, options: .atomic)
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: runner.path)
        guard let helperResource = Bundle.main.url(forResource: "agent-pty", withExtension: nil) else { throw error("Embedded PTY helper missing.") }
        let helper = root.appendingPathComponent("agent-pty")
        try Data(contentsOf: helperResource).write(to: helper, options: .atomic)
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        let plist: [String: Any] = [
            "Label": label, "ProgramArguments": ["/bin/sh", runner.path, root.path],
            "RunAtLoad": true, "KeepAlive": ["SuccessfulExit": false],
            "ThrottleInterval": 15, "ProcessType": "Background",
            "StandardOutPath": root.appendingPathComponent("supervisor.log").path,
            "StandardErrorPath": root.appendingPathComponent("supervisor.log").path,
            "EnvironmentVariables": ["PATH": "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"]
        ]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0).write(to: job, options: .atomic)
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: job.path)
    }
    static func setStartup(_ enabled: Bool) throws {
        let fm = FileManager.default
        if enabled {
            try prepare()
            try fm.createDirectory(at: loginJob.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(contentsOf: job).write(to: loginJob, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: loginJob.path)
            let ui: [String: Any] = ["Label": "com.zeroflaglabs.commandercompanion.ui",
                "ProgramArguments": ["/usr/bin/open", "-g", "-a", Bundle.main.bundlePath, "--args", "--minimised"],
                "RunAtLoad": true, "ProcessType": "Background"]
            try PropertyListSerialization.data(fromPropertyList: ui, format: .xml, options: 0).write(to: loginUI, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: loginUI.path)
        } else {
            if fm.fileExists(atPath: loginJob.path) { try fm.removeItem(at: loginJob) }
            if fm.fileExists(atPath: loginUI.path) { try fm.removeItem(at: loginUI) }
        }
    }
    static func connect() throws {
        guard try agents().isEmpty else { return }
        try prepare()
        if loaded() {
            let r = try run("/bin/launchctl", ["kickstart", target])
            if r.code != 0 { throw error(r.text) }
        } else {
            let r = try run("/bin/launchctl", ["bootstrap", domain, (startup ? loginJob : job).path])
            if r.code != 0 { throw error(r.text) }
        }
    }
    static func disconnect(_ observed: [AgentRecord]) throws {
        if loaded() {
            let r = try run("/bin/launchctl", ["bootout", target])
            if r.code != 0 { throw error(r.text) }
        }
        // External agents: only signal the same exact process seen by the user.
        for a in try agents() where observed.contains(a) {
            guard try agents().contains(a) else { continue }
            if kill(a.pid, SIGINT) != 0 && errno != ESRCH { throw error("Could not interrupt the agent safely.") }
        }
    }
    static func send(_ line: String) throws {
        guard loaded() else { throw error("This session was started outside Commander Companion.") }
        guard !line.contains("\n"), !line.contains("\r"), line.utf8.count <= 4096 else { throw error("Enter one line at a time.") }
        let fd = open(fifo.path, O_WRONLY | O_NONBLOCK | O_NOFOLLOW)
        guard fd >= 0 else { throw error("Terminal input is not available yet.") }
        defer { close(fd) }
        var st = stat()
        guard fstat(fd, &st) == 0, (st.st_mode & S_IFMT) == S_IFIFO, st.st_uid == getuid() else { throw error("Invalid terminal input channel.") }
        let bytes = Array((line + "\n").utf8)
        let count = bytes.withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
        guard count == bytes.count else { throw error("Terminal input could not be sent.") }
    }
    static func tail() -> String {
        guard let h = try? FileHandle(forReadingFrom: log) else { return "" }
        defer { try? h.close() }
        let end = (try? h.seekToEnd()) ?? 0
        try? h.seek(toOffset: end > 131072 ? end - 131072 : 0)
        let data = (try? h.readToEnd()) ?? Data()
        return String(decoding: data, as: UTF8.self)

    }
}
