// Made by Nordan
import CryptoKit
import Foundation
import Security

/// A version of the form 1.2.3, compared as numbers.
public struct Version: Comparable, Hashable, Sendable, CustomStringConvertible {
    let parts: [Int]

    /// Accepts 1.2.3 and v1.2.3, nothing else.
    public init?(_ text: String) {
        let numbers = (text.hasPrefix("v") ? text.dropFirst() : Substring(text)).split(separator: ".", omittingEmptySubsequences: false)
        guard numbers.count == 3, numbers.allSatisfy({ (1...9).contains($0.count) && $0.allSatisfy { ("0"..."9").contains($0) } }) else { return nil }
        parts = numbers.compactMap { Int($0) }
    }

    public static func < (a: Version, b: Version) -> Bool { a.parts.lexicographicallyPrecedes(b.parts) }
    public var description: String { parts.map(String.init).joined(separator: ".") }
}

/// A published release of AppleCraft.
public struct Release: Equatable, Sendable {
    public let version: Version
    /// The tag as GitHub has it, rebuilt from the checked numbers.
    let tag: String

    public var page: URL { AppUpdate.repository.appending(path: "releases/tag/\(tag)") }
    func file(_ name: String) -> URL { AppUpdate.repository.appending(path: "releases/download/\(tag)/\(name)") }
    var archive: String { "AppleCraft-\(version)-arm64.zip" }
}

/// Finds and installs new versions of AppleCraft from its GitHub releases.
public enum AppUpdate {
    static let repository = URL(string: "https://github.com/nordandev/AppleCraft")!
    private static let latest = URL(string: "https://api.github.com/repos/nordandev/AppleCraft/releases/latest")!
    private static let bundleID = "dev.nordan.AppleCraft"

    /// No cookies, no cache and no headers beyond the two GitHub asks for.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.httpAdditionalHeaders = ["User-Agent": "AppleCraft"]
        return URLSession(configuration: configuration)
    }()

    /// The newest release, or `nil` when none is published.
    public static func check() async throws -> Release? {
        var request = URLRequest(url: latest)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        return try release(from: data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    static func release(from data: Data, status: Int) throws -> Release? {
        // GitHub answers 404 until the first release exists.
        if status == 404 { return nil }
        guard status == 200 else { throw Problem("GitHub answered with code \(status).") }
        struct Answer: Decodable {
            let tag_name: String
            let draft: Bool
            let prerelease: Bool
        }
        let answer = try JSONDecoder().decode(Answer.self, from: data)
        guard !answer.draft, !answer.prerelease, let version = Version(answer.tag_name) else { return nil }
        return Release(version: version, tag: (answer.tag_name.hasPrefix("v") ? "v" : "") + version.description)
    }

    /// The SHA-256 of one file in a SHA256SUMS.txt, as lowercase hex.
    static func checksum(of file: String, in sums: String) -> String? {
        for line in sums.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: " ", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let hash = parts[0].lowercased()
            var name = parts[1].trimmingCharacters(in: .whitespaces)
            if name.hasPrefix("*") { name.removeFirst() }
            if name == file, hash.count == 64, hash.allSatisfy(\.isHexDigit) { return hash }
        }
        return nil
    }

    /// Only a copy in an Applications folder that AppleCraft can write to is replaced.
    public static func canInstall(over app: URL) -> Bool {
        let folder = app.deletingLastPathComponent().standardizedFileURL.path
        let allowed = ["/Applications", URL.homeDirectory.appending(path: "Applications").path]
        return app.pathExtension == "app" && allowed.contains(folder) && FileManager.default.isWritableFile(atPath: folder)
    }

    /// Downloads, checks and swaps in the release. On any failure `app` stays as it is.
    public static func install(_ release: Release, over app: URL) async throws {
        guard canInstall(over: app) else { throw Problem("AppleCraft can only update itself in an Applications folder.") }
        let files = FileManager.default
        let folder = files.temporaryDirectory.appending(path: "AppleCraft-update-\(UUID().uuidString)")
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: folder) }

        let zip = folder.appending(path: release.archive)
        try files.moveItem(at: try await download(release.file(release.archive)), to: zip)
        let sums = String(decoding: try await fetch(release.file("SHA256SUMS.txt")), as: UTF8.self)
        try replace(app, with: release, zip: zip, sums: sums, in: folder)
    }

    /// CI uses the same checks with a local archive on a disposable Mac.
    static func replace(_ app: URL, with release: Release, zip: URL, sums: String, in folder: URL) throws {
        guard canInstall(over: app) else { throw Problem("AppleCraft can only update itself in an Applications folder.") }
        guard let expected = checksum(of: release.archive, in: sums) else { throw Problem("The release lists no checksum for \(release.archive).") }
        let actual = SHA256.hash(data: try Data(contentsOf: zip)).map { String(format: "%02x", $0) }.joined()
        guard actual == expected else { throw Problem("The download does not match its checksum.") }

        let unpacked = folder.appending(path: "unpacked")
        try Shell.run("/usr/bin/ditto", ["-x", "-k", zip.path, unpacked.path])
        let new = unpacked.appending(path: "AppleCraft.app")
        let info = NSDictionary(contentsOf: new.appending(path: "Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == bundleID,
              (info?["CFBundleShortVersionString"] as? String).flatMap(Version.init) == release.version else {
            throw Problem("The download is not AppleCraft \(release.version).")
        }
        try Shell.run("/usr/bin/codesign", ["--verify", "--strict", "--deep", new.path])
        if let signer = team(of: app), team(of: new) != signer { throw Problem("The download is signed by someone else.") }
        _ = try FileManager.default.replaceItemAt(app, withItemAt: new)
    }

    private static func fetch(_ url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Problem("\(url.lastPathComponent) could not be downloaded.") }
        return data
    }

    /// The downloaded file, which the caller moves away at once.
    private static func download(_ url: URL) async throws -> URL {
        let (file, response) = try await session.download(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Problem("\(url.lastPathComponent) could not be downloaded.") }
        return file
    }

    /// The team identifier of the signature, `nil` for an ad-hoc signature.
    static func team(of app: URL) -> String? {
        var code: SecStaticCode?
        var info: CFDictionary?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess else { return nil }
        return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }
}
