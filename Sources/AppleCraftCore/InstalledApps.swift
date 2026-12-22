// Made by Nordan
import Foundation

public struct InstalledApp: Identifiable, Hashable, Sendable {
    public let name: String
    public let bundleID: String
    public let version: String
    public let url: URL
    public var id: URL { url }
}

/// A file an app left in the user's Library.
public struct Leftover: Identifiable, Hashable, Sendable {
    public let url: URL
    public let size: Int64
    /// The name is exactly the app's identifier or name, so it is preselected.
    public let exact: Bool
    public var id: URL { url }
}

public enum InstalledApps {
    private static func items(in folder: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
    }

    private static func read(_ url: URL) -> InstalledApp? {
        guard let info = NSDictionary(contentsOf: url.appending(path: "Contents/Info.plist")),
              let id = info["CFBundleIdentifier"] as? String else { return nil }
        return InstalledApp(
            name: url.deletingPathExtension().lastPathComponent,
            bundleID: id,
            version: info["CFBundleShortVersionString"] as? String ?? "",
            url: url
        )
    }

    /// Apps in both Applications folders and one level of subfolders. Apps from
    /// Apple and AppleCraft itself are left out.
    public static func scan() -> [InstalledApp] {
        let roots = [URL(filePath: "/Applications"), URL.homeDirectory.appending(path: "Applications")]
        let top = roots.flatMap(items)
        let nested = top.filter { $0.pathExtension != "app" && (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }.flatMap(items)
        return (top + nested)
            .filter { $0.pathExtension == "app" }
            .compactMap(read)
            .filter { !$0.bundleID.hasPrefix("com.apple.") && $0.bundleID != "dev.nordan.AppleCraft" }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static let folders = [
        "Application Scripts", "Application Support", "Caches", "Containers", "Cookies", "Group Containers",
        "HTTPStorages", "LaunchAgents", "Logs", "Preferences", "Saved Application State", "WebKit",
    ]

    /// Whether a file belongs to the app: `true` for an exact match, `false`
    /// for a helper or a shared container, `nil` for someone else's file.
    static func belongs(_ file: String, in folder: String, to app: InstalledApp, others: [String]) -> Bool? {
        let id = app.bundleID.lowercased()
        // A short or odd identifier could match far too much.
        guard id.count >= 5, id.contains("."), !id.contains("/") else { return nil }
        let ending = [".plist", ".savedState", ".binarycookies"].first { file.hasSuffix($0) } ?? ""
        let stem = file.dropLast(ending.count).lowercased()
        if stem == id || (folder == "Application Support" && file == app.name) { return true }
        // com.foo.App.beta can be another installed app, not a helper of com.foo.App.
        let taken = others.map { $0.lowercased() }.contains { $0.hasPrefix(id + ".") && (stem == $0 || stem.hasPrefix($0 + ".")) }
        if stem.hasPrefix(id + "."), !taken { return false }
        return folder == "Group Containers" && stem.hasSuffix("." + id) ? false : nil
    }

    /// Files of the app in the user's Library, the app itself not included.
    public static func leftovers(of app: InstalledApp, installed: [InstalledApp]) -> [Leftover] {
        let others = installed.map(\.bundleID).filter { $0 != app.bundleID }
        return folders.flatMap { folder in
            items(in: .libraryDirectory.appending(path: folder)).compactMap { url in
                belongs(url.lastPathComponent, in: folder, to: app, others: others)
                    .map { Leftover(url: url, size: Trash.size(url), exact: $0) }
            }
        }
    }

    public static func size(of app: InstalledApp) -> Int64 { Trash.size(app.url) }

    /// The app goes first, so when macOS refuses it, its data stays.
    public static func uninstall(_ app: InstalledApp, with leftovers: [URL]) throws {
        let running = String(decoding: try Shell.run("/bin/ps", ["-axo", "comm="]), as: UTF8.self)
        if running.split(separator: "\n").contains(where: { $0.hasPrefix(app.url.path + "/") }) {
            throw Problem("\(app.name) is running. Quit it and try again.")
        }
        try Trash.move(app.url)
        do {
            try Trash.move(all: leftovers)
        } catch {
            throw Problem("\(app.name) is in the Trash, but some of its files stayed. \(error.localizedDescription)")
        }
    }
}
