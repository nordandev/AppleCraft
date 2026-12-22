// Made by Nordan
import Foundation

/// A launch agent or daemon another app installed.
public struct StartupItem: Identifiable, Hashable, Sendable {
    public enum Scope: String, CaseIterable, Identifiable, Sendable {
        case user = "Only for you"
        case everyone = "For every user"
        case system = "System services"
        public var id: Self { self }
    }

    public let label: String
    public let program: String
    public let url: URL
    public let scope: Scope
    public var enabled: Bool
    public var id: URL { url }
    /// System services need an administrator, so they are listed only.
    public var canChange: Bool { scope != .system }
}

public enum Startup {
    private static let launchctl = "/bin/launchctl"
    private static var session: String { "gui/\(getuid())" }

    /// `launchctl print-disabled` lists `"label" => disabled`, or `true` on
    /// older systems. A label it leaves out follows its property list.
    static func overrides(_ output: String) -> [String: Bool] {
        output.split(separator: "\n").reduce(into: [:]) { list, line in
            let parts = line.components(separatedBy: "=>")
            guard parts.count == 2 else { return }
            let label = parts[0].trimmingCharacters(in: CharacterSet(charactersIn: "\" \t"))
            switch parts[1].trimmingCharacters(in: .whitespaces) {
            case "enabled", "false": list[label] = true
            case "disabled", "true": list[label] = false
            default: break
            }
        }
    }

    public static func scan() throws -> [StartupItem] {
        func disabled(_ domain: String) throws -> [String: Bool] {
            overrides(String(decoding: try Shell.run(launchctl, ["print-disabled", domain]), as: UTF8.self))
        }
        let user = try disabled(session)
        let system = (try? disabled("system")) ?? [:]
        let folders: [(StartupItem.Scope, URL)] = [
            (.user, .libraryDirectory.appending(path: "LaunchAgents")),
            (.everyone, URL(filePath: "/Library/LaunchAgents")),
            (.system, URL(filePath: "/Library/LaunchDaemons")),
        ]
        return folders.flatMap { scope, folder -> [StartupItem] in
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            return files.filter { $0.pathExtension == "plist" }.compactMap { url -> StartupItem? in
                guard let info = NSDictionary(contentsOf: url), let label = info["Label"] as? String,
                      !label.hasPrefix("com.apple.") else { return nil }
                let program = info["Program"] as? String ?? (info["ProgramArguments"] as? [String])?.first ?? ""
                let enabled = (scope == .system ? system : user)[label] ?? !(info["Disabled"] as? Bool ?? false)
                return StartupItem(label: label, program: program, url: url, scope: scope, enabled: enabled)
            }
        }
        .sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
    }

    /// Turns an agent on or off now and at the next login. Its file stays.
    public static func set(_ item: StartupItem, enabled: Bool) throws {
        guard item.canChange else { throw Problem("\(item.label) is a system service") }
        let service = "\(session)/\(item.label)"
        try Shell.run(launchctl, [enabled ? "enable" : "disable", service])
        // This fails when the agent is already in the wanted state.
        _ = try? Shell.run(launchctl, enabled ? ["bootstrap", session, item.url.path] : ["bootout", service])
    }
}
