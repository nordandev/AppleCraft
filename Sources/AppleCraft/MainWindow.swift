// Made by Nordan
import AppleCraftCore
import SwiftUI

struct MainWindow: View {
    @Environment(Model.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            List(selection: Binding(get: { model.page }, set: { if let page = $0 { model.page = page } })) {
                Section("Modules") { rows(Page.modules) }
                Section("Tools") { rows(Page.tools) }
            }
            .navigationSplitViewColumnWidth(min: 235, ideal: 240, max: 300)
        } detail: {
            detail
                .navigationTitle(model.query.isEmpty ? model.page.title : "Search")
                .safeAreaInset(edge: .top) { UpdateNotice() }
        }
        .searchable(text: $model.query, placement: .sidebar, prompt: "Search tweaks and apps")
        .task { await model.loadSettings() }
        .task { await model.watchUpdates() }
        .alert("AppleCraft could not finish", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.problem ?? "")
        }
    }

    private func rows(_ pages: [Page]) -> some View {
        ForEach(pages) { page in
            Label {
                HStack {
                    Text(page.title)
                    Spacer()
                    if page.isBeta { BetaBadge() }
                    if page == .history, !model.settings.changed.isEmpty {
                        Text(model.settings.changed.count, format: .number)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            } icon: {
                Image(systemName: page.symbol)
            }
        }
    }

    @ViewBuilder private var detail: some View {
        if !model.query.isEmpty {
            SearchPage()
        } else {
            switch model.page {
            case .apps: AppsPage()
            case .tweaks: TweaksPage(areas: Area.tweaks)
            case .privacy: TweaksPage(areas: [.privacy])
            case .startup: StartupPage()
            case .uninstall: UninstallPage()
            case .battery: BatteryPage()
            case .cleanup: CleanupPage()
            case .history: HistoryPage()
            }
        }
    }
}

/// A quiet line above the page when a new version is out.
private struct UpdateNotice: View {
    @Environment(Model.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let ready = model.updateReady {
            bar("AppleCraft \(ready.version) is ready") {
                Button("Restart now") { model.restart() }.buttonStyle(.craftProminent)
            }
        } else if let update = model.update {
            bar("AppleCraft \(update.version) is available") {
                Button("Later") { model.postponeUpdate() }
                if model.canInstallUpdate {
                    Button("Install") { model.installUpdate() }.buttonStyle(.craftProminent)
                } else {
                    Button("Open release page") { openURL(update.page) }.buttonStyle(.craftProminent)
                }
            }
            .disabled(model.updating)
        }
    }

    private func bar(_ text: String, @ViewBuilder buttons: () -> some View) -> some View {
        HStack(spacing: 10) {
            if model.updating { ProgressView().controlSize(.small) }
            Text(text)
            Spacer()
            buttons()
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

struct SearchPage: View {
    @Environment(Model.self) private var model

    var body: some View {
        let settings = Setting.all.filter { $0.matches(model.query) }
        let apps = Homebrew.apps.filter { $0.name.localizedStandardContains(model.query) }
        if settings.isEmpty && apps.isEmpty {
            ContentUnavailableView.search(text: model.query)
                .plainPage()
        } else {
            Form {
                if !settings.isEmpty {
                    Section("Tweaks") { ForEach(settings) { SettingRow(setting: $0) } }
                }
                if !apps.isEmpty {
                    Section("Applications") { ForEach(apps) { CatalogRow(app: $0) } }
                }
            }
            .craftForm()
            .installBar()
        }
    }
}
