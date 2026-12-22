// Made by Nordan
import AppKit

// Run only on a disposable runner. Launch a copy installed from the DMG.
@main
struct LaunchCheck {
    @MainActor static func main() async throws {
        precondition(ProcessInfo.processInfo.environment["APPLECRAFT_VM"] == "1")
        let path = URL(filePath: CommandLine.arguments[1])
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        let app = try await NSWorkspace.shared.openApplication(at: path, configuration: config)
        defer { if !app.isTerminated { app.forceTerminate() } }
        for _ in 0..<120 {
            if app.isFinishedLaunching || app.isTerminated { break }
            try await Task.sleep(for: .milliseconds(250))
        }
        try await Task.sleep(for: .seconds(3))
        guard app.bundleIdentifier == "dev.nordan.AppleCraft", app.isFinishedLaunching,
              !app.isTerminated, app.terminate() else {
            throw Check.failedToLaunch
        }
        for _ in 0..<40 {
            if app.isTerminated {
                print("AppleCraft launched and quit.")
                return
            }
            try await Task.sleep(for: .milliseconds(250))
        }
        throw Check.failedToQuit
    }

    enum Check: Error { case failedToLaunch, failedToQuit }
}
