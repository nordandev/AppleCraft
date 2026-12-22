// Made by Nordan
import AppleCraftCore
import SwiftUI

enum Page: String, CaseIterable, Identifiable {
    case apps, tweaks, privacy, startup, uninstall, battery, cleanup, history
    var id: Self { self }

    static let modules: [Page] = [.apps, .tweaks, .privacy, .startup, .uninstall]
    static let tools: [Page] = [.battery, .cleanup, .history]

    var title: String {
        switch self {
        case .apps: "Applications"
        case .tweaks: "Tweaks"
        case .privacy: "Privacy"
        case .startup: "Startup"
        case .uninstall: "Uninstall"
        case .battery: "Battery"
        case .cleanup: "Cleanup"
        case .history: "History"
        }
    }

    var symbol: String {
        switch self {
        case .apps: "square.grid.2x2"
        case .tweaks: "slider.horizontal.3"
        case .privacy: "hand.raised"
        case .startup: "power"
        case .uninstall: "trash"
        case .battery: "battery.75percent"
        case .cleanup: "sparkles"
        case .history: "clock.arrow.circlepath"
        }
    }

    var isBeta: Bool { self == .battery || self == .cleanup }
}

/// Runs blocking work away from the main thread.
func background<Value: Sendable>(_ work: @escaping @Sendable () throws -> Value) async throws -> Value {
    try await Task.detached(priority: .userInitiated, operation: work).value
}

@MainActor @Observable
final class Model {
    var page: Page = UserDefaults.standard.string(forKey: "page").flatMap(Page.init) ?? .apps
    var query = ""
    var problem: String?

    // MARK: Settings

    private(set) var settings = SettingsState()
    private(set) var busySettings: Set<String> = []

    func loadSettings() async {
        await attempt { self.settings = try await background { try SettingsEngine.state() } }
    }

    func set(_ setting: Setting, on: Bool) {
        change([setting]) { try SettingsEngine.set($0, on: on) }
    }

    func undo(_ settings: [Setting]) {
        change(settings) { try SettingsEngine.undo($0) }
    }

    private func change(_ settings: [Setting], _ work: @escaping @Sendable (Setting) throws -> Void) {
        // Changes share one file with saved values, so they run one at a time.
        guard busySettings.isEmpty else { return }
        busySettings = Set(settings.map(\.id))
        Task {
            await attempt { try await background { try settings.forEach(work) } }
            await loadSettings()
            busySettings = []
        }
    }

    // MARK: Homebrew

    private(set) var hasHomebrew = Homebrew.available
    private(set) var installed = Homebrew.Installed()
    private(set) var loadingInstalled = false
    var selectedCasks: Set<String> = []
    /// Names of the apps still to install, the current one first.
    private(set) var installing: [CatalogApp] = []

    func loadInstalled() async {
        hasHomebrew = Homebrew.available
        guard hasHomebrew, !loadingInstalled else { return }
        loadingInstalled = true
        await attempt { self.installed = try await background { try Homebrew.installed() } }
        loadingInstalled = false
    }

    func install(_ apps: [CatalogApp]) {
        guard installing.isEmpty else { return }
        installing = apps
        let upgrades = installed.casks
        Task {
            var failures: [String] = []
            while let app = installing.first {
                let cask = app.cask, upgrade = upgrades.contains(cask)
                do {
                    try await background { try Homebrew.install(cask, upgrade: upgrade) }
                    selectedCasks.remove(cask)
                } catch {
                    failures.append("\(app.name): \(error.localizedDescription)")
                }
                if !installing.isEmpty { installing.removeFirst() }
            }
            if !failures.isEmpty { problem = failures.joined(separator: "\n") }
            await loadInstalled()
        }
    }

    /// The app being installed finishes, the rest is dropped.
    func stopInstalling() {
        installing = Array(installing.prefix(1))
    }

    // MARK: Uninstall

    private(set) var apps: [InstalledApp]?

    func loadApps() async {
        apps = try? await background { InstalledApps.scan() }
    }

    private(set) var uninstalling = false

    func uninstall(_ app: InstalledApp, with files: [URL]) async -> Bool {
        uninstalling = true
        defer { uninstalling = false }
        let done = await attempt { try await background { try InstalledApps.uninstall(app, with: files) } }
        await loadApps()
        return done
    }

    // MARK: Startup

    private(set) var startup: [StartupItem]?

    func loadStartup() async {
        await attempt { self.startup = try await background { try Startup.scan() } }
        startup = startup ?? []
    }

    func set(_ item: StartupItem, enabled: Bool) {
        if let index = startup?.firstIndex(of: item) { startup?[index].enabled = enabled }
        Task {
            await attempt { try await background { try Startup.set(item, enabled: enabled) } }
            await loadStartup()
        }
    }

    // MARK: Cleanup

    private(set) var junk: [Junk]?
    private(set) var cleaning = false
    var selectedJunk: Set<URL> = []

    func loadJunk() async {
        junk = nil
        junk = (try? await background { Cleanup.scan() }) ?? []
        selectedJunk.formIntersection((junk ?? []).map(\.url))
    }

    func clean() {
        let items = (junk ?? []).filter { selectedJunk.contains($0.url) }
        cleaning = true
        Task {
            await attempt { try await background { try Cleanup.clean(items) } }
            cleaning = false
            await loadJunk()
        }
    }

    // MARK: Updates

    /// A newer release the window offers.
    private(set) var update: Release?
    /// The release swapped in, waiting for a restart.
    private(set) var updateReady: Release?
    private(set) var updating = false
    /// What Check now found.
    private(set) var updateStatus: String?
    /// Versions hidden with Later until the next start.
    private var later: Set<Version> = []

    private var mode: UpdateMode {
        UserDefaults.standard.string(forKey: "updates").flatMap(UpdateMode.init) ?? .notify
    }

    private var current: Version? {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String).flatMap(Version.init)
    }

    var canInstallUpdate: Bool { AppUpdate.canInstall(over: Bundle.main.bundleURL) }

    /// Checks at start and then once a day while the window is open.
    func watchUpdates() async {
        while !Task.isCancelled {
            if mode != .off { await checkForUpdate(reporting: false) }
            try? await Task.sleep(for: .seconds(24 * 60 * 60))
        }
    }

    func checkForUpdate(reporting: Bool) async {
        guard let current else {
            if reporting { updateStatus = "This copy of AppleCraft has no version." }
            return
        }
        let found: Release?
        do {
            found = try await AppUpdate.check()
        } catch {
            if reporting { updateStatus = error.localizedDescription }
            return
        }
        guard let found else {
            if reporting { updateStatus = "No release has been published yet." }
            return
        }
        guard found.version > current else {
            if reporting { updateStatus = "AppleCraft is up to date." }
            return
        }
        if reporting { updateStatus = "AppleCraft \(found.version) is available." }
        guard updateReady?.version != found.version else { return }
        let tried = UserDefaults.standard.string(forKey: "updateTried").flatMap(Version.init)
        if mode == .install, canInstallUpdate, tried != found.version {
            // Each version is tried once by itself, then it waits for a click.
            UserDefaults.standard.set(found.version.description, forKey: "updateTried")
            while isBusy { try? await Task.sleep(for: .seconds(30)) }
            // A failure stays quiet here and leaves the notice with its Install button.
            if (try? await install(found)) != nil { return }
        }
        if !later.contains(found.version) || reporting { update = found }
    }

    /// The Install button.
    func installUpdate() {
        guard let update else { return }
        guard !isBusy else {
            problem = "AppleCraft is still busy. Try again when it is done."
            return
        }
        Task { await attempt { try await install(update) } }
    }

    private func install(_ release: Release) async throws {
        guard !updating else { return }
        updating = true
        defer { updating = false }
        try await AppUpdate.install(release, over: Bundle.main.bundleURL)
        update = nil
        updateReady = release
    }

    func postponeUpdate() {
        if let update { later.insert(update.version) }
        update = nil
    }

    /// Opens the new copy and quits this one.
    func restart() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, error in
            Task { @MainActor in
                if let error { self.problem = error.localizedDescription } else { NSApplication.shared.terminate(nil) }
            }
        }
    }

    /// An update never swaps the app while it changes something.
    private var isBusy: Bool {
        !installing.isEmpty || !busySettings.isEmpty || cleaning || uninstalling
    }

    // MARK: Saved data

    func removeSavedData() {
        do {
            try purgeSavedData()
            UserDefaults.standard.removePersistentDomain(forName: "dev.nordan.AppleCraft")
            NSApplication.shared.terminate(nil)
        } catch {
            problem = error.localizedDescription
        }
    }

    @discardableResult
    private func attempt(_ work: () async throws -> Void) async -> Bool {
        do {
            try await work()
            return true
        } catch {
            problem = error.localizedDescription
            return false
        }
    }
}
