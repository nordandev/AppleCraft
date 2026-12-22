// Made by Nordan
import Foundation

public struct CatalogApp: Identifiable, Hashable, Sendable {
    public let name: String
    public let cask: String
    public let category: String
    public let openSource: Bool
    public var id: String { cask }
}

/// Installs and updates apps through Homebrew.
public enum Homebrew {
    public struct Installed: Sendable, Equatable {
        public var casks: Set<String> = []
        /// Newest version of each outdated cask.
        public var outdated: [String: String] = [:]
        public init() {}
    }

    /// Homebrew's folder on Apple Silicon.
    private static let brew = "/opt/homebrew/bin/brew"
    public static let website = URL(string: "https://brew.sh")!
    public static var available: Bool { FileManager.default.isExecutableFile(atPath: brew) }

    static func outdated(_ json: Data) throws -> [String: String] {
        struct List: Decodable {
            struct Cask: Decodable {
                let name: String
                let current_version: String
            }
            let casks: [Cask]
        }
        let list = try JSONDecoder().decode(List.self, from: json)
        return Dictionary(list.casks.map { ($0.name, $0.current_version) }) { first, _ in first }
    }

    public static func installed() throws -> Installed {
        var result = Installed()
        let list = String(decoding: try Shell.run(brew, ["list", "--cask", "-1"]), as: UTF8.self)
        result.casks = Set(list.split(separator: "\n").map(String.init))
        result.outdated = try outdated(try Shell.run(brew, ["outdated", "--cask", "--json=v2"]))
        return result
    }

    /// Installs one app, or updates it when it is already installed.
    public static func install(_ cask: String, upgrade: Bool) throws {
        try Shell.run(brew, [upgrade ? "upgrade" : "install", "--cask", cask])
    }

    static func check(_ casks: [String]) throws {
        try Shell.run(brew, ["info", "--cask", "--json=v2"] + casks)
    }

    public static var categories: [String] { catalog.map(\.0) }

    public static let apps: [CatalogApp] = catalog.flatMap { category, apps in
        apps.map { CatalogApp(name: $0.0, cask: $0.1, category: category, openSource: $0.2) }
    }

    // Casks that run a .pkg installer are left out, because they ask for a
    // password in a terminal.
    private static let catalog: [(String, [(String, String, Bool)])] = [
        ("Browsers", [
            ("Brave", "brave-browser", true), ("Chrome", "google-chrome", false), ("Edge", "microsoft-edge", false),
            ("Firefox", "firefox", true), ("Helium", "helium-browser", true), ("LibreWolf", "librewolf", true),
            ("Mullvad Browser", "mullvad-browser", true), ("Orion", "orion", false), ("Tor Browser", "tor-browser", true),
            ("Ungoogled Chromium", "ungoogled-chromium", true), ("Vivaldi", "vivaldi", false), ("Zen", "zen", true),
        ]),
        ("Chat and mail", [
            ("Discord", "discord", false), ("Element", "element", true), ("Proton Mail", "proton-mail", true),
            ("Signal", "signal", true), ("Slack", "slack", false), ("Telegram", "telegram", true),
            ("Thunderbird", "thunderbird", true), ("WhatsApp", "whatsapp", false),
        ]),
        ("Development", [
            ("Bruno", "bruno", true), ("DBeaver", "dbeaver-community", true), ("Docker Desktop", "docker-desktop", false),
            ("Fork", "fork", false), ("Ghostty", "ghostty", true), ("GitHub Desktop", "github", true),
            ("iTerm2", "iterm2", true), ("JetBrains Toolbox", "jetbrains-toolbox", false), ("kitty", "kitty", true),
            ("OrbStack", "orbstack", false), ("Postman", "postman", false), ("Sublime Text", "sublime-text", false),
            ("UTM", "utm", true), ("Visual Studio Code", "visual-studio-code", false), ("VSCodium", "vscodium", true),
            ("Zed", "zed", true),
        ]),
        ("Documents", [
            ("Anki", "anki", true), ("calibre", "calibre", true), ("LibreOffice", "libreoffice", true),
            ("Notion", "notion", false), ("Obsidian", "obsidian", false), ("ONLYOFFICE", "onlyoffice", true),
            ("Skim", "skim", true), ("Zotero", "zotero", true),
        ]),
        ("Games", [
            ("CrossOver", "crossover", false), ("Epic Games Launcher", "epic-games", false), ("Heroic", "heroic", true),
            ("Prism Launcher", "prismlauncher", true), ("Steam", "steam", false),
        ]),
        ("Media", [
            ("Audacity", "audacity", true), ("Blender", "blender", true), ("Figma", "figma", false), ("GIMP", "gimp", true),
            ("HandBrake", "handbrake-app", true), ("IINA", "iina", true), ("Inkscape", "inkscape", true),
            ("Krita", "krita", true), ("OBS Studio", "obs", true), ("Spotify", "spotify", false), ("VLC", "vlc", true),
        ]),
        ("Utilities", [
            ("1Password", "1password", false), ("Bitwarden", "bitwarden", true), ("Cyberduck", "cyberduck", true),
            ("KeePassXC", "keepassxc", true), ("Keka", "keka", false), ("LinearMouse", "linearmouse", true),
            ("LocalSend", "localsend", true), ("LuLu", "lulu", true), ("Maccy", "maccy", true),
            ("MonitorControl", "monitorcontrol", true), ("Proton VPN", "protonvpn", true), ("Raycast", "raycast", false),
            ("Rectangle", "rectangle", true), ("Stats", "stats", true), ("Syncthing", "syncthing-app", true),
            ("Transmission", "transmission", true),
        ]),
    ]
}
