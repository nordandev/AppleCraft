// Made by Nordan
import Foundation

public enum Area: String, CaseIterable, Identifiable, Sendable {
    case finder = "Finder"
    case dock = "Dock and Mission Control"
    case windows = "Windows and dialogs"
    case keyboard = "Keyboard"
    case screenshots = "Screenshots"
    case privacy = "Privacy"

    public var id: Self { self }
    /// Privacy has its own page.
    public static let tweaks: [Area] = [.finder, .dock, .windows, .keyboard, .screenshots]
}

/// A hidden macOS setting: one or more keys in the preferences database.
public struct Setting: Identifiable, Sendable {
    enum Value: Sendable {
        case bool(Bool), int(Int), double(Double), text(String)

        var object: Any {
            switch self {
            case .bool(let value): value
            case .int(let value): value
            case .double(let value): value
            case .text(let value): value
            }
        }
    }

    struct Key: Sendable {
        let domain: String
        let name: String
        let on: Value
    }

    /// What makes a running system pick the change up.
    enum Takes: Sendable {
        case restart(String), reopen, login
    }

    public let id: String
    public let area: Area
    public let title: String
    let takes: Takes
    let keys: [Key]

    init(_ id: String, _ area: Area, _ takes: Takes, _ title: String, _ keys: (String, String, Value)...) {
        self.id = id
        self.area = area
        self.takes = takes
        self.title = title
        self.keys = keys.map { Key(domain: $0.0, name: $0.1, on: $0.2) }
    }

    /// The first key and value, as the row shows them.
    public var detail: String {
        let more = keys.count > 1 ? "  +\(keys.count - 1)" : ""
        return "\(keys[0].domain) \(keys[0].name) = \(Preferences.text(keys[0].on.object))\(more)"
    }

    public var note: String {
        switch takes {
        case .restart(let process): "\(process) restarts when you change this."
        case .reopen: "Open apps show the change after you reopen them."
        case .login: "The change shows after you log out and in again."
        }
    }

    public func matches(_ query: String) -> Bool {
        title.localizedStandardContains(query) || keys.contains { $0.name.localizedStandardContains(query) }
    }
}

extension Setting {
    public static func find(_ id: String) -> Setting? { all.first { $0.id == id } }

    public static let all: [Setting] = {
        let global = Preferences.global
        let finder = "com.apple.finder", dock = "com.apple.dock", capture = "com.apple.screencapture"
        let stores = "com.apple.desktopservices"
        let finderApp = Takes.restart("Finder"), dockApp = Takes.restart("Dock"), captureApp = Takes.restart("SystemUIServer")
        return [
            Setting("finder-extensions", .finder, finderApp, "Show all file extensions", (global, "AppleShowAllExtensions", .bool(true))),
            Setting("finder-hidden", .finder, finderApp, "Show hidden files", (finder, "AppleShowAllFiles", .bool(true))),
            Setting("finder-path", .finder, finderApp, "Show the path bar", (finder, "ShowPathbar", .bool(true))),
            Setting("finder-status", .finder, finderApp, "Show the status bar", (finder, "ShowStatusBar", .bool(true))),
            Setting("finder-title", .finder, finderApp, "Show the full path in the window title", (finder, "_FXShowPosixPathInTitle", .bool(true))),
            Setting("finder-folders", .finder, finderApp, "Keep folders on top when sorting by name", (finder, "_FXSortFoldersFirst", .bool(true))),
            Setting("finder-search", .finder, finderApp, "Search the current folder first", (finder, "FXDefaultSearchScope", .text("SCcf"))),
            Setting("finder-rename", .finder, finderApp, "Change file extensions without a warning", (finder, "FXEnableExtensionChangeWarning", .bool(false))),
            Setting("finder-trash", .finder, finderApp, "Delete files from the Trash after 30 days", (finder, "FXRemoveOldTrashItems", .bool(true))),
            Setting("finder-quit", .finder, finderApp, "Add Quit to the Finder menu", (finder, "QuitMenuItem", .bool(true))),

            Setting("dock-hide", .dock, dockApp, "Hide the Dock automatically", (dock, "autohide", .bool(true))),
            Setting("dock-delay", .dock, dockApp, "Show a hidden Dock without a delay", (dock, "autohide-delay", .double(0))),
            Setting("dock-speed", .dock, dockApp, "Speed up the Dock animation", (dock, "autohide-time-modifier", .double(0.15))),
            Setting("dock-recent", .dock, dockApp, "Hide recent apps in the Dock", (dock, "show-recents", .bool(false))),
            Setting("dock-scale", .dock, dockApp, "Minimize windows with the scale effect", (dock, "mineffect", .text("scale"))),
            Setting("dock-into", .dock, dockApp, "Minimize windows into the app icon", (dock, "minimize-to-application", .bool(true))),
            Setting("dock-dim", .dock, dockApp, "Dim the icons of hidden apps", (dock, "showhidden", .bool(true))),
            Setting("dock-running", .dock, dockApp, "Show only running apps", (dock, "static-only", .bool(true))),
            Setting("dock-spaces", .dock, dockApp, "Keep Spaces in a fixed order", (dock, "mru-spaces", .bool(false))),
            Setting("dock-group", .dock, dockApp, "Group windows by app in Mission Control", (dock, "expose-group-apps", .bool(true))),

            Setting("win-drag", .windows, .login, "Move windows by dragging anywhere with Control and Command", (global, "NSWindowShouldDragOnGesture", .bool(true))),
            Setting("win-save", .windows, .reopen, "Open save dialogs expanded",
                    (global, "NSNavPanelExpandedStateForSaveMode", .bool(true)), (global, "NSNavPanelExpandedStateForSaveMode2", .bool(true))),
            Setting("win-print", .windows, .reopen, "Open print dialogs expanded",
                    (global, "PMPrintingExpandedStateForPrint", .bool(true)), (global, "PMPrintingExpandedStateForPrint2", .bool(true))),
            Setting("win-animation", .windows, .reopen, "Open new windows without an animation", (global, "NSAutomaticWindowAnimationsEnabled", .bool(false))),

            Setting("key-hold", .keyboard, .login, "Repeat a held key instead of showing accents", (global, "ApplePressAndHoldEnabled", .bool(false))),
            Setting("key-repeat", .keyboard, .login, "Repeat keys faster", (global, "KeyRepeat", .int(2)), (global, "InitialKeyRepeat", .int(15))),
            Setting("key-spelling", .keyboard, .reopen, "Turn off automatic spelling correction", (global, "NSAutomaticSpellingCorrectionEnabled", .bool(false))),
            Setting("key-capitals", .keyboard, .reopen, "Turn off automatic capital letters", (global, "NSAutomaticCapitalizationEnabled", .bool(false))),
            Setting("key-quotes", .keyboard, .reopen, "Turn off smart quotes and dashes",
                    (global, "NSAutomaticQuoteSubstitutionEnabled", .bool(false)), (global, "NSAutomaticDashSubstitutionEnabled", .bool(false))),
            Setting("key-period", .keyboard, .reopen, "Turn off the period after two spaces", (global, "NSAutomaticPeriodSubstitutionEnabled", .bool(false))),

            Setting("shot-shadow", .screenshots, captureApp, "Capture windows without a shadow", (capture, "disable-shadow", .bool(true))),
            Setting("shot-preview", .screenshots, captureApp, "Skip the floating preview", (capture, "show-thumbnail", .bool(false))),
            Setting("shot-jpg", .screenshots, captureApp, "Save screenshots as JPG", (capture, "type", .text("jpg"))),
            Setting("shot-date", .screenshots, captureApp, "Leave the date out of file names", (capture, "include-date", .bool(false))),

            Setting("privacy-ads", .privacy, .login, "Turn off personalized Apple ads", ("com.apple.AdLib", "allowApplePersonalizedAdvertising", .bool(false))),
            Setting("privacy-crash", .privacy, .login, "Hide crash report dialogs", ("com.apple.CrashReporter", "DialogType", .text("none"))),
            Setting("privacy-icloud", .privacy, .reopen, "Save new documents to this Mac by default", (global, "NSDocumentSaveNewDocumentsToCloud", .bool(false))),
            Setting("privacy-network", .privacy, .login, "Leave no .DS_Store files on network drives", (stores, "DSDontWriteNetworkStores", .bool(true))),
            Setting("privacy-usb", .privacy, .login, "Leave no .DS_Store files on USB drives", (stores, "DSDontWriteUSBStores", .bool(true))),
        ]
    }()
}

/// One key as the inspector shows it.
public struct KeyState: Identifiable, Sendable {
    public let domain: String
    public let key: String
    public let current: String
    public let target: String
    /// The value Undo writes, when AppleCraft changed the key.
    public let original: String?
    public var id: String { domain + key }
}

/// The state of every setting at one moment.
public struct SettingsState: Sendable {
    public var on: Set<String> = []
    /// Settings that differ from the values before AppleCraft.
    public var changed: [String] = []
    public init() {}
}

/// Reads and changes settings. The value from before the first change is saved
/// to disk before anything is written, so every change can be undone.
public enum SettingsEngine {
    public static func state() throws -> SettingsState {
        var state = SettingsState()
        state.on = Set(Setting.all.filter(isOn).map(\.id))
        let changed = try Store.load().originals.keys
        state.changed = Setting.all.map(\.id).filter(changed.contains)
        return state
    }

    public static func keys(of setting: Setting) throws -> [KeyState] {
        let saved = try Store.load().originals[setting.id]
        return try setting.keys.enumerated().map { index, key in
            KeyState(
                domain: key.domain,
                key: key.name,
                current: Preferences.text(Preferences.read(key.domain, key.name)),
                target: Preferences.text(key.on.object),
                original: try saved.flatMap { $0.indices.contains(index) ? $0[index] : nil }.map { Preferences.text(try $0.value()) }
            )
        }
    }

    static func isOn(_ setting: Setting) -> Bool {
        setting.keys.allSatisfy { Preferences.same(Preferences.read($0.domain, $0.name), $0.on.object) }
    }

    static func current(_ setting: Setting) throws -> [Original] {
        try setting.keys.map { try Original(domain: $0.domain, key: $0.name, value: Preferences.read($0.domain, $0.name)) }
    }

    /// The values to write so that the setting ends up on or off.
    static func plan(_ setting: Setting, on: Bool, saved: [Original]?) throws -> [Original] {
        if on {
            return try setting.keys.map { try Original(domain: $0.domain, key: $0.name, value: $0.on.object) }
        }
        if let saved, saved.count == setting.keys.count {
            let wasOn = try zip(setting.keys, saved).allSatisfy { Preferences.same(try $1.value(), $0.on.object) }
            if !wasOn { return saved }
        }
        return try setting.keys.map { try Original(domain: $0.domain, key: $0.name, value: nil) }
    }

    public static func set(_ setting: Setting, on: Bool) throws {
        var store = try Store.load()
        let target = try plan(setting, on: on, saved: store.originals[setting.id])
        if store.originals[setting.id] == nil {
            store.originals[setting.id] = try current(setting)
            try store.save()
        }
        try write(target, setting)
        if try matches(target, store.originals[setting.id] ?? []) {
            store.originals[setting.id] = nil
            try store.save()
        }
    }

    /// Puts back the values from before the first change.
    public static func undo(_ setting: Setting) throws {
        var store = try Store.load()
        guard let saved = store.originals[setting.id] else { return }
        guard saved.count == setting.keys.count else { throw Problem("The saved values of \"\(setting.title)\" are incomplete") }
        try write(saved, setting)
        store.originals[setting.id] = nil
        try store.save()
    }

    static func matches(_ a: [Original], _ b: [Original]) throws -> Bool {
        guard a.count == b.count else { return false }
        return try zip(a, b).allSatisfy { Preferences.same(try $0.value(), try $1.value()) }
    }

    private static func write(_ target: [Original], _ setting: Setting) throws {
        for item in target { try Preferences.write(item.domain, item.key, try item.value()) }
        guard try matches(current(setting), target) else {
            throw Problem("macOS did not keep the change to \"\(setting.title)\"")
        }
        // The process starts again by itself. This fails only when it is not running.
        if case .restart(let process) = setting.takes { _ = try? Shell.run("/usr/bin/killall", [process]) }
    }
}
