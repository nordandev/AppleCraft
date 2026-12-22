// Made by Nordan
import Foundation

/// Moves files to the Trash and measures them. AppleCraft never deletes a
/// user's file directly.
enum Trash {
    /// Only an app bundle, an item inside a folder of the user's Library or
    /// the npm cache may go to the Trash.
    static func allows(_ url: URL, home: URL) -> Bool {
        let parts = url.pathComponents
        if parts.contains("..") { return false }
        func inside(_ folder: URL) -> Int? {
            let base = folder.pathComponents
            return parts.count > base.count && Array(parts.prefix(base.count)) == base ? parts.count - base.count : nil
        }
        if url.pathExtension == "app",
           inside(URL(filePath: "/Applications")) != nil || inside(home.appending(path: "Applications")) != nil {
            return true
        }
        if parts == home.appending(path: ".npm/_cacache").pathComponents { return true }
        return inside(home.appending(path: "Library")).map { $0 >= 2 } ?? false
    }

    static func move(_ url: URL) throws {
        guard allows(url, home: .homeDirectory) else {
            throw Problem("\(url.path) is outside the folders AppleCraft cleans")
        }
        try FileManager.default.trashItem(at: url, resultingItemURL: nil)
    }

    /// Moves every item and reports the ones macOS refused.
    static func move(all urls: [URL]) throws {
        var failures: [String] = []
        for url in urls {
            do { try move(url) } catch { failures.append(error.localizedDescription) }
        }
        if let first = failures.first {
            throw Problem(failures.count == 1 ? first : "\(failures.count) of \(urls.count) items stayed. \(first)")
        }
    }

    /// Space a file or folder takes on disk. Links are not followed.
    static func size(_ url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey, .isRegularFileKey]
        func own(_ url: URL) -> Int64 {
            guard let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true else { return 0 }
            return Int64(values.totalFileAllocatedSize ?? 0)
        }
        guard let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys)) else { return own(url) }
        return files.reduce(own(url)) { total, item in total + ((item as? URL).map(own) ?? 0) }
    }
}
