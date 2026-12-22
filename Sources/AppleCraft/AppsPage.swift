// Made by Nordan
import AppleCraftCore
import SwiftUI

struct AppsPage: View {
    @Environment(Model.self) private var model
    /// Empty for all categories.
    @State private var category = ""

    var body: some View {
        let outdated = Homebrew.apps.filter { model.installed.outdated[$0.cask] != nil }
        Form {
            if !model.hasHomebrew {
                Section {
                    HStack {
                        RowLabel(title: "Homebrew is not installed", detail: "AppleCraft installs and updates apps with it.", monospaced: false)
                        Spacer()
                        Link("Open brew.sh", destination: Homebrew.website)
                    }
                }
            }
            ForEach(Homebrew.categories.filter { category.isEmpty || category == $0 }, id: \.self) { name in
                Section(name) {
                    ForEach(Homebrew.apps.filter { $0.category == name }) { CatalogRow(app: $0) }
                }
            }
        }
        .craftForm()
        .installBar()
        .task { await model.loadInstalled() }
        .toolbar {
            ToolbarItem {
                Picker("Category", selection: $category) {
                    Text("All categories").tag("")
                    ForEach(Homebrew.categories, id: \.self) { Text($0).tag($0) }
                }
                // The toolbar shows icons only, and these choices have none.
                .labelStyle(.titleOnly)
                // The text sat close to the left end of the capsule.
                .padding(.leading, 6)
            }
            ToolbarSpacer(.fixed)
            ToolbarItem {
                Button("Update all", systemImage: "arrow.triangle.2.circlepath") { model.install(outdated) }
                    .labelStyle(.titleAndIcon)
                    .disabled(outdated.isEmpty || !model.installing.isEmpty)
            }
        }
    }
}

struct CatalogRow: View {
    @Environment(Model.self) private var model
    let app: CatalogApp

    var body: some View {
        let installed = model.installed.casks.contains(app.cask)
        let update = model.installed.outdated[app.cask]
        CheckRow(title: app.name, isOn: Binding(
            get: { model.selectedCasks.contains(app.cask) },
            set: { if $0 { model.selectedCasks.insert(app.cask) } else { model.selectedCasks.remove(app.cask) } }
        )) {
            RowLabel(title: app.name, detail: app.cask)
        } trailing: {
            HStack(spacing: 14) {
                if app.openSource {
                    Text("Open source").font(.caption).foregroundStyle(.secondary)
                }
                if let update {
                    Text("Update to \(update)").font(.callout).foregroundStyle(Color.craftAccent)
                } else if installed {
                    Label("Installed", systemImage: "checkmark").font(.callout).foregroundStyle(.secondary)
                }
            }
            .padding(.trailing, 8)
        }
        .disabled(!model.hasHomebrew || (installed && update == nil))
        // The catalog is long, so its rows are lower than the rows of other pages.
        .padding(.vertical, -4)
    }
}

extension View {
    func installBar() -> some View { modifier(InstallBar()) }
}

private struct InstallBar: ViewModifier {
    @Environment(Model.self) private var model

    func body(content: Content) -> some View {
        let selected = Homebrew.apps.filter { model.selectedCasks.contains($0.cask) }
        content.actionBar(shown: !selected.isEmpty || !model.installing.isEmpty) {
            if let current = model.installing.first {
                ProgressView().controlSize(.small)
                Text("Installing \(current.name)")
                if model.installing.count > 1 {
                    Text("\(model.installing.count - 1) more to go").foregroundStyle(.secondary)
                }
                Spacer()
                Button("Stop after this app") { model.stopInstalling() }
                    .disabled(model.installing.count < 2)
            } else {
                Text(selected.count == 1 ? "1 app selected" : "\(selected.count) apps selected")
                Spacer()
                Button("Clear") { model.selectedCasks = [] }
                Button("Install") { model.install(selected) }.buttonStyle(.craftProminent)
            }
        }
    }
}
