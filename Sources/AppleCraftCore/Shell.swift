// Made by Nordan
import Foundation

/// An error with a sentence the window can show as it is.
public struct Problem: LocalizedError, Equatable {
    public let text: String
    public init(_ text: String) { self.text = text }
    public var errorDescription: String? { text }
}

enum Shell {
    private final class Box: @unchecked Sendable {
        var data = Data()
    }

    /// Runs a tool by absolute path and returns what it printed. The call blocks.
    @discardableResult
    static func run(_ tool: String, _ arguments: [String]) throws -> Data {
        let process = Process()
        let output = Pipe(), errors = Pipe()
        process.executableURL = URL(filePath: tool)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = errors
        try process.run()

        // Both pipes are drained at once, so a full one never stops the tool.
        let box = Box(), group = DispatchGroup()
        let handle = errors.fileHandleForReading
        DispatchQueue.global().async(group: group) { box.data = handle.readDataToEndOfFile() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        group.wait()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let lines = String(decoding: box.data, as: UTF8.self).split(separator: "\n")
            let name = URL(filePath: tool).lastPathComponent
            throw Problem("\(name): \(lines.last.map(String.init) ?? "stopped with code \(process.terminationStatus)")")
        }
        return data
    }
}
