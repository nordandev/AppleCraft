// Made by Nordan
import Foundation

/// A cache or log that its app creates again when it needs it.
public struct Junk: Identifiable, Hashable, Sendable {
    public enum Kind: String, CaseIterable, Identifiable, Sendable {
        case caches = "App caches"
        case logs = "Logs"
        case developer = "Developer tools"
        public var id: Self { self }
    }

    public let kind: Kind
    public let name: String
    public let url: URL
    public let size: Int64
    public var id: URL { url }
}

public enum Cleanup {
    /// Smaller items only make the list longer.
    private static let smallest: Int64 = 1_000_000

    public static func scan() -> [Junk] {
        var found: [Junk] = []
        func add(_ kind: Junk.Kind, _ name: String, _ url: URL) {
            let size = Trash.size(url)
            if size >= smallest { found.append(Junk(kind: kind, name: name, url: url, size: size)) }
        }
        for (kind, folder) in [(Junk.Kind.caches, "Caches"), (.logs, "Logs")] {
            let items = (try? FileManager.default.contentsOfDirectory(at: .libraryDirectory.appending(path: folder), includingPropertiesForKeys: nil)) ?? []
            // macOS protects its own caches and rebuilds them on its own schedule.
            for url in items where !url.lastPathComponent.hasPrefix("com.apple.") && !url.lastPathComponent.hasPrefix(".") {
                add(kind, url.lastPathComponent, url)
            }
        }
        let xcode = URL.libraryDirectory.appending(path: "Developer/Xcode")
        add(.developer, "Xcode build data", xcode.appending(path: "DerivedData"))
        add(.developer, "Xcode device support files", xcode.appending(path: "iOS DeviceSupport"))
        add(.developer, "npm cache", .homeDirectory.appending(path: ".npm/_cacache"))
        return found.sorted { $0.size > $1.size }
    }

    public static func clean(_ items: [Junk]) throws {
        try Trash.move(all: items.map(\.url))
    }
}
