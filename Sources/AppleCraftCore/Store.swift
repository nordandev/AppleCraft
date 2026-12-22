// Made by Nordan
import Foundation

/// The value a key had before AppleCraft changed it.
public struct Original: Codable, Equatable, Sendable {
    let domain: String
    let key: String
    /// A property list with the value, or `nil` when the key was not set.
    let before: Data?

    init(domain: String, key: String, value: Any?) throws {
        self.domain = domain
        self.key = key
        before = try value.map { try PropertyListSerialization.data(fromPropertyList: ["value": $0], format: .xml, options: 0) }
    }

    func value() throws -> Any? {
        guard let before else { return nil }
        let list = try PropertyListSerialization.propertyList(from: before, format: nil) as? [String: Any]
        guard let value = list?["value"] else { throw Problem("The saved value of \(key) is damaged") }
        return value
    }
}

/// The one file AppleCraft keeps: original values of the settings it changed.
struct Store: Codable, Equatable {
    var originals: [String: [Original]] = [:]

    static let folder = URL.applicationSupportDirectory.appending(path: "dev.nordan.AppleCraft", directoryHint: .isDirectory)
    private static let file = folder.appending(path: "originals.plist")

    /// A damaged file is an error, so a change never overwrites saved originals.
    static func load() throws -> Store {
        do {
            return try PropertyListDecoder().decode(Store.self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            return Store()
        }
    }

    func save() throws {
        if originals.isEmpty { return try Self.purge() }
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        try PropertyListEncoder().encode(self).write(to: Self.file, options: .atomic)
    }

    static func purge() throws {
        do {
            try FileManager.default.removeItem(at: folder)
        } catch CocoaError.fileNoSuchFile {}
    }
}

/// Removes what AppleCraft saved on this Mac.
public func purgeSavedData() throws {
    try Store.purge()
}
