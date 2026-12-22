// Made by Nordan
import AppleCraftCore
import SwiftUI

struct UninstallPage: View {
    @Environment(Model.self) private var model
    @State private var chosen: InstalledApp?

    var body: some View {
        Group {
            if let apps = model.apps {
                if apps.isEmpty {
                    ContentUnavailableView("No apps to uninstall", systemImage: "trash",
                                           description: Text("Apps that come with macOS are not listed."))
                        .plainPage()
                } else {
                    Form {
                        Section("Installed apps") {
                            ForEach(apps) { app in
                                HStack(spacing: 10) {
                                    AppIcon(url: app.url, size: 28)
                                    RowLabel(title: app.name, detail: app.bundleID)
                                    Spacer()
                                    Text(app.version).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                                    Button("Uninstall") { chosen = app }
                                }
                            }
                        }
                    }
                    .craftForm()
                }
            } else {
                ProgressView().plainPage()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.craftBase)
        .task { await model.loadApps() }
        .sheet(item: $chosen) { UninstallSheet(app: $0) }
    }
}

struct AppIcon: View {
    let url: URL
    let size: CGFloat
    /// Each icon is read from disk once, so long lists scroll smoothly.
    private static var cache: [URL: NSImage] = [:]

    var body: some View {
        Image(nsImage: Self.icon(url))
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    private static func icon(_ url: URL) -> NSImage {
        if let icon = cache[url] { return icon }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        cache[url] = icon
        return icon
    }
}

private struct UninstallSheet: View {
    @Environment(Model.self) private var model
    @Environment(\.dismiss) private var dismiss
    let app: InstalledApp
    @State private var leftovers: [Leftover]?
    @State private var appSize: Int64 = 0
    @State private var selected: Set<URL> = []
    @State private var working = false

    var body: some View {
        let files = leftovers ?? []
        let total = files.filter { selected.contains($0.url) }.reduce(appSize) { $0 + $1.size }
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                AppIcon(url: app.url, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Uninstall \(app.name)").font(.title3.weight(.semibold))
                    Text("The app and the selected files go to the Trash.").foregroundStyle(.secondary)
                }
            }
            .padding(20)

            Form {
                if leftovers == nil {
                    ProgressView().frame(maxWidth: .infinity)
                } else {
                    Section("Files in your Library") {
                        if files.isEmpty { Text("None found").foregroundStyle(.secondary) }
                        ForEach(files) { file in
                            CheckRow(title: file.url.lastPathComponent, isOn: Binding(
                                get: { selected.contains(file.url) },
                                set: { if $0 { selected.insert(file.url) } else { selected.remove(file.url) } }
                            )) {
                                RowLabel(
                                    title: file.url.deletingLastPathComponent().lastPathComponent,
                                    detail: file.url.lastPathComponent
                                )
                            } trailing: {
                                Text(file.size.fileSize).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Move \(total.fileSize) to Trash", role: .destructive) {
                    working = true
                    Task {
                        _ = await model.uninstall(app, with: files.map(\.url).filter(selected.contains))
                        dismiss()
                    }
                }
                .disabled(leftovers == nil)
            }
            .padding(16)
        }
        .disabled(working)
        .frame(width: 520, height: 460)
        .task {
            let app = app, installed = model.apps ?? []
            let found = try? await AppleCraft.background { (InstalledApps.leftovers(of: app, installed: installed), InstalledApps.size(of: app)) }
            appSize = found?.1 ?? 0
            selected = Set((found?.0 ?? []).filter(\.exact).map(\.url))
            leftovers = found?.0 ?? []
        }
    }
}
