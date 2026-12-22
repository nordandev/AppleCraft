// Made by Nordan
import Foundation
import Testing
@testable import AppleCraftCore

@Suite struct CoreTests {
    @Test func settingsNeverShareAKey() {
        #expect(Set(Setting.all.map(\.id)).count == Setting.all.count)
        let keys = Setting.all.flatMap(\.keys).map { $0.domain + " " + $0.name }
        #expect(Set(keys).count == keys.count, "two settings would undo each other")
    }

    @Test func valuesMacOSTreatsAlikeAreEqual() {
        #expect(Preferences.same(1, true))
        #expect(Preferences.same("YES", true))
        #expect(Preferences.same(0.15000001, 0.15))
        #expect(!Preferences.same("genie", "scale"))
        #expect(!Preferences.same(nil, false))
        #expect(Preferences.same(nil, nil))
    }

    @Test func turningOffRestoresTheValueFromBefore() throws {
        let setting = try #require(Setting.find("dock-speed"))
        let saved = [try Original(domain: "com.apple.dock", key: "autohide-time-modifier", value: 0.7)]
        #expect(try SettingsEngine.plan(setting, on: false, saved: saved) == saved)
    }

    @Test func turningOffASettingThatWasOnClearsTheKey() throws {
        let setting = try #require(Setting.find("dock-hide"))
        let saved = [try Original(domain: "com.apple.dock", key: "autohide", value: 1)]
        #expect(try SettingsEngine.plan(setting, on: false, saved: saved)[0].before == nil)
        #expect(try SettingsEngine.plan(setting, on: false, saved: nil)[0].before == nil)
    }

    @Test func onlyAppsAndLibraryItemsCanGoToTheTrash() {
        let home = URL(filePath: "/Users/me")
        for good in ["/Applications/Foo.app", "/Applications/Tools/Foo.app", "/Users/me/Applications/Foo.app",
                     "/Users/me/Library/Caches/com.foo", "/Users/me/.npm/_cacache"] {
            #expect(Trash.allows(URL(filePath: good), home: home), "\(good)")
        }
        for bad in ["/", "/Applications", "/Users/me", "/Users/me/Library", "/Users/me/Library/Caches", "/Users/me/Documents/a",
                    "/System/Library/a/b", "/Users/me/Library/Caches/../../Documents", "/Library/Caches/x"] {
            #expect(!Trash.allows(URL(filePath: bad), home: home), "\(bad)")
        }
    }

    private func app(_ name: String, _ id: String) -> InstalledApp {
        InstalledApp(name: name, bundleID: id, version: "", url: URL(filePath: "/Applications/\(name).app"))
    }

    @Test func exactFilesArePreselectedAndHelpersAreNot() {
        let foo = app("Foo", "com.acme.Foo")
        func check(_ folder: String, _ file: String) -> Bool? { InstalledApps.belongs(file, in: folder, to: foo, others: []) }
        #expect(check("Preferences", "com.acme.foo.plist") == true)
        #expect(check("Saved Application State", "com.acme.Foo.savedState") == true)
        #expect(check("Application Support", "Foo") == true)
        #expect(check("Caches", "com.acme.Foo.helper") == false)
        #expect(check("Group Containers", "AB12CD34EF.com.acme.Foo") == false)
    }

    @Test func filesOfOtherAppsAreNeverMatched() {
        let foo = app("Foo", "com.acme.Foo")
        for file in ["com.acme.Foo.beta", "com.acme.Foo.beta.plist", "com.acme.Foobar", "com.acme", "Foo"] {
            #expect(InstalledApps.belongs(file, in: "Caches", to: foo, others: ["com.acme.Foo.beta"]) == nil, "\(file)")
        }
        #expect(InstalledApps.belongs("app.thing", in: "Caches", to: app("App", "app"), others: []) == nil)
    }

    @Test func bothFormsOfTheStartupListAreRead() {
        for (off, on) in [("disabled", "enabled"), ("true", "false")] {
            let list = Startup.overrides("disabled services = {\n\t\"com.foo.a\" => \(off)\n\t\"com.foo.b\" => \(on)\n}")
            #expect(list == ["com.foo.a": false, "com.foo.b": true])
        }
    }

    @Test func aDischargingBatteryHasNegativePower() throws {
        let battery = try #require(Battery([
            "CurrentCapacity": 76, "DesignCapacity": 6000, "AppleRawMaxCapacity": 5400, "CycleCount": 214,
            "Temperature": 3045, "Voltage": 12000, "Amperage": NSNumber(value: UInt64(bitPattern: -1000)),
        ]))
        #expect(battery.health == 0.9)
        #expect(abs(battery.watts + 12) < 0.01)
        #expect(battery.celsius == 30.45)
    }

    @Test func readingsAreAlsoFoundInBatteryData() throws {
        let battery = try #require(Battery(["CurrentCapacity": 76, "BatteryData": ["DesignCapacity": 4629, "NominalChargeCapacity": 4544]]))
        #expect(battery.design == 4629 && battery.capacity == 4544)
        #expect(battery.celsius == nil)
    }

    @Test func updatesAreReadFromJSON() throws {
        let json = #"{"formulae":[],"casks":[{"name":"firefox","installed_versions":["139.0"],"current_version":"140.0"}]}"#
        #expect(try Homebrew.outdated(Data(json.utf8)) == ["firefox": "140.0"])
        #expect(Set(Homebrew.apps.map(\.cask)).count == Homebrew.apps.count)
    }

    @Test func versionsAreReadAndComparedAsNumbers() throws {
        #expect(Version("1.2.3")?.description == "1.2.3")
        #expect(Version("v1.2.3") == Version("1.2.3"))
        for bad in ["1.2", "1.2.3.4", "v1.2.x", "1..3", "V1.2.3", "1.2.3-beta", " 1.2.3", "", "1.2.٣"] {
            #expect(Version(bad) == nil, "\(bad)")
        }
        #expect(try #require(Version("1.10.0")) > #require(Version("1.9.9")))
        #expect(try #require(Version("2.0.0")) > #require(Version("1.99.99")))
    }

    @Test func aMissingReleaseIsNoUpdate() throws {
        #expect(try AppUpdate.release(from: Data(), status: 404) == nil)
        #expect(throws: Problem.self) { try AppUpdate.release(from: Data(), status: 500) }
    }

    @Test func onlyFinishedReleasesWithPlainTagsCount() throws {
        func release(_ tag: String, draft: Bool = false, pre: Bool = false) throws -> Release? {
            let json = #"{"tag_name":"\#(tag)","draft":\#(draft),"prerelease":\#(pre),"html_url":"https://example.com"}"#
            return try AppUpdate.release(from: Data(json.utf8), status: 200)
        }
        let found = try #require(try release("v1.4.0"))
        #expect(found.version == Version("1.4.0"))
        #expect(found.page.absoluteString == "https://github.com/nordandev/AppleCraft/releases/tag/v1.4.0")
        #expect(try release("1.4.0")?.page.absoluteString == "https://github.com/nordandev/AppleCraft/releases/tag/1.4.0")
        #expect(try release("v1.4.0", draft: true) == nil)
        #expect(try release("v1.4.0", pre: true) == nil)
        #expect(try release("nightly") == nil)
    }

    @Test func checksumsAreReadFromSHA256SUMS() {
        let hash = String(repeating: "ab", count: 32)
        let sums = "\(hash)  AppleCraft-1.4.0-arm64.zip\n\(String(repeating: "cd", count: 32)) *Other.zip\nnot a line\n"
        #expect(AppUpdate.checksum(of: "AppleCraft-1.4.0-arm64.zip", in: sums) == hash)
        #expect(AppUpdate.checksum(of: "Other.zip", in: sums) == String(repeating: "cd", count: 32))
        #expect(AppUpdate.checksum(of: "Missing.zip", in: sums) == nil)
        #expect(AppUpdate.checksum(of: "Short.zip", in: "abc  Short.zip") == nil)
    }

    @Test func savedPreferencesKeepTheirTypesAndMissingKeys() throws {
        let values: [Any?] = [nil, true, 2, 0.15, "scale"]
        let originals = try values.enumerated().map {
            try Original(domain: "dev.nordan.test", key: String($0.offset), value: $0.element)
        }
        let store = Store(originals: ["test": originals])
        let data = try PropertyListEncoder().encode(store)
        let copy = try PropertyListDecoder().decode(Store.self, from: data)
        #expect(copy == store)
        for (original, value) in zip(try #require(copy.originals["test"]), values) {
            #expect(try Preferences.same(original.value(), value))
        }
    }

    @Test func updatesRequireAnApplicationsFolder() {
        for path in ["/tmp/AppleCraft.app", "/Applications/Subfolder/AppleCraft.app", "/Applications/AppleCraft.zip"] {
            #expect(!AppUpdate.canInstall(over: URL(filePath: path)))
        }
    }
}

/// These change the Mac they run on. They run only with APPLECRAFT_VM=1, which
/// is set in a virtual machine and nowhere else.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["APPLECRAFT_VM"] == "1"))
struct LiveTests {
    @Test(arguments: Setting.all.map(\.id)) func settingChangesAndComesBack(_ id: String) throws {
        let setting = try #require(Setting.find(id))
        let before = try SettingsEngine.current(setting)
        let wasOn = SettingsEngine.isOn(setting)
        try SettingsEngine.set(setting, on: !wasOn)
        #expect(SettingsEngine.isOn(setting) == !wasOn)
        #expect(try SettingsEngine.state().changed.contains(id))
        try SettingsEngine.undo(setting)
        #expect(try SettingsEngine.current(setting) == before)
        #expect(try !SettingsEngine.state().changed.contains(id))
    }

    @Test func anAgentTurnsOffAndOn() throws {
        let label = "dev.nordan.test-agent"
        let folder = URL.libraryDirectory.appending(path: "LaunchAgents")
        let url = folder.appending(path: "\(label).plist")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try PropertyListEncoder().encode(Agent(Label: label, ProgramArguments: ["/bin/sleep", "60"])).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        func item() throws -> StartupItem { try #require(try Startup.scan().first { $0.label == label }) }
        try Startup.set(try item(), enabled: false)
        #expect(try !item().enabled)
        try Startup.set(try item(), enabled: true)
        #expect(try item().enabled)
        _ = try? Shell.run("/bin/launchctl", ["bootout", "gui/\(getuid())/\(label)"])
    }

    private struct Agent: Encodable {
        let Label: String
        let ProgramArguments: [String]
    }

    @Test func anAppGoesToTheTrashWithItsFiles() throws {
        let files = FileManager.default
        let app = URL.homeDirectory.appending(path: "Applications/Craft Test.app")
        let cache = URL.libraryDirectory.appending(path: "Caches/dev.nordan.crafttest")
        try files.createDirectory(at: app.appending(path: "Contents"), withIntermediateDirectories: true)
        try files.createDirectory(at: cache, withIntermediateDirectories: true)
        let info: NSDictionary = ["CFBundleIdentifier": "dev.nordan.crafttest", "CFBundleShortVersionString": "1.0"]
        try info.write(to: app.appending(path: "Contents/Info.plist"))
        let installed = InstalledApps.scan()
        let found = try #require(installed.first { $0.bundleID == "dev.nordan.crafttest" })
        let leftovers = InstalledApps.leftovers(of: found, installed: installed)
        #expect(leftovers.map(\.url.lastPathComponent) == ["dev.nordan.crafttest"])
        try InstalledApps.uninstall(found, with: leftovers.map(\.url))
        #expect(!files.fileExists(atPath: app.path) && !files.fileExists(atPath: cache.path))
    }

    @Test(.enabled(if: Homebrew.available)) func homebrewKnowsEveryApp() throws {
        _ = try Homebrew.installed()
        try Homebrew.check(Homebrew.apps.map(\.cask))
    }

    @Test func cleanupMovesOnlySelectedCaches() throws {
        let files = FileManager.default
        let root = URL.libraryDirectory.appending(path: "Caches")
        let selected = root.appending(path: UUID().uuidString)
        let kept = root.appending(path: UUID().uuidString)
        defer {
            try? files.removeItem(at: selected)
            try? files.removeItem(at: kept)
        }
        for url in [selected, kept] {
            try files.createDirectory(at: url, withIntermediateDirectories: true)
            try Data(repeating: 42, count: 2_000_000).write(to: url.appending(path: "test"))
        }
        let scanned = Cleanup.scan()
        let item = try #require(scanned.first { $0.url.path == selected.path })
        #expect(scanned.contains { $0.url.path == kept.path })
        try Cleanup.clean([item])
        #expect(!files.fileExists(atPath: selected.path))
        #expect(files.fileExists(atPath: kept.path))
    }

    @Test func purgeRemovesSavedValues() throws {
        let original = try Original(domain: "dev.nordan.test", key: "test", value: 42)
        let store = Store(originals: ["test": [original]])
        try #require(try Store.load().originals.isEmpty)
        try store.save()
        #expect(try Store.load() == store)
        try purgeSavedData()
        #expect(!FileManager.default.fileExists(atPath: Store.folder.path))
        #expect(try Store.load().originals.isEmpty)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["APPLECRAFT_PACKAGES"] != nil))
    func updaterChecksAndReplacesALocalCopy() throws {
        let files = FileManager.default
        let dist = URL(filePath: try #require(ProcessInfo.processInfo.environment["APPLECRAFT_PACKAGES"]))
        let source = dist.appending(path: "AppleCraft.app")
        let plist = try #require(NSDictionary(contentsOf: source.appending(path: "Contents/Info.plist")))
        let tag = try #require(plist["CFBundleShortVersionString"] as? String)
        let release = Release(version: try #require(Version(tag)), tag: tag)
        let zip = dist.appending(path: release.archive)
        let sums = try String(contentsOf: dist.appending(path: "SHA256SUMS.txt"), encoding: .utf8)
        let folder = files.temporaryDirectory.appending(path: UUID().uuidString)
        let apps = URL.homeDirectory.appending(path: "Applications")
        let app = apps.appending(path: "\(UUID().uuidString).app")
        try files.createDirectory(at: apps, withIntermediateDirectories: true)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        defer {
            try? files.removeItem(at: app)
            try? files.removeItem(at: folder)
        }
        try files.copyItem(at: source, to: app)
        let marker = app.appending(path: "old-copy")
        try Data().write(to: marker)
        let wrong = String(repeating: "0", count: 64) + "  " + release.archive
        #expect(throws: Problem.self) {
            try AppUpdate.replace(app, with: release, zip: zip, sums: wrong, in: folder)
        }
        #expect(files.fileExists(atPath: marker.path))
        try AppUpdate.replace(app, with: release, zip: zip, sums: sums, in: folder)
        #expect(!files.fileExists(atPath: marker.path))
        try Shell.run("/usr/bin/codesign", ["--verify", "--strict", "--deep", app.path])
    }
}
