// Made by Nordan
import SwiftUI

@main
struct AppleCraftApp: App {
    @State private var model = Model()
    @AppStorage("appearance") private var appearance = Appearance.system

    var body: some Scene {
        Window("AppleCraft", id: "main") {
            MainWindow()
                .environment(model)
                .preferredColorScheme(appearance.scheme)
                .frame(minWidth: 820, minHeight: 540)
        }
        .defaultSize(width: 1120, height: 740)

        Settings {
            SettingsView()
                .environment(model)
                .preferredColorScheme(appearance.scheme)
        }
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system = "System", light = "Light", dark = "Dark"
    var id: Self { self }

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum UpdateMode: String, CaseIterable, Identifiable {
    case off, notify, install
    var id: Self { self }

    var title: String {
        switch self {
        case .off: "Off"
        case .notify: "Notify"
        case .install: "Install automatically"
        }
    }
}
