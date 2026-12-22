// Made by Nordan
import AppleCraftCore
import SwiftUI

struct TweaksPage: View {
    let areas: [Area]

    var body: some View {
        Form {
            ForEach(areas) { area in
                Section(area.rawValue) {
                    ForEach(Setting.all.filter { $0.area == area }) { SettingRow(setting: $0) }
                }
            }
        }
        .craftForm()
    }
}

struct SettingRow: View {
    @Environment(Model.self) private var model
    let setting: Setting
    @State private var showsKeys = false

    var body: some View {
        HStack(spacing: 10) {
            SwitchRow(title: setting.title, detail: setting.detail,
                      isOn: Binding(get: { model.settings.on.contains(setting.id) }, set: { model.set(setting, on: $0) }))
                .disabled(!model.busySettings.isEmpty)
            Button("Show what changes", systemImage: "info.circle") { showsKeys = true }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Show what changes")
                .popover(isPresented: $showsKeys, arrowEdge: .trailing) { KeysView(setting: setting) }
        }
    }
}

/// Every key a setting writes, with the value now, the target and the value Undo writes.
struct KeysView: View {
    let setting: Setting
    @State private var keys: [KeyState] = []
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(setting.title).font(.headline)
                Text(setting.note).font(.callout).foregroundStyle(.secondary)
            }
            if let problem { Text(problem).foregroundStyle(.red) }
            ForEach(keys) { key in
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(key.domain) \(key.key)").font(.caption.monospaced()).textSelection(.enabled)
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 3) {
                        line("Current", key.current)
                        line("When on", key.target)
                        if let original = key.original { line("Undo", original) }
                    }
                }
            }
        }
        .padding(18)
        .frame(width: 380, alignment: .leading)
        .task {
            do {
                let setting = setting
                keys = try await AppleCraft.background { try SettingsEngine.keys(of: setting) }
            } catch {
                problem = error.localizedDescription
            }
        }
    }

    private func line(_ name: String, _ value: String) -> some View {
        GridRow {
            Text(name).foregroundStyle(.secondary)
            Text(value).monospaced()
        }
        .font(.callout)
    }
}

struct HistoryPage: View {
    @Environment(Model.self) private var model

    var body: some View {
        let changed = model.settings.changed.compactMap(Setting.find)
        Group {
            if changed.isEmpty {
                ContentUnavailableView("No changes to undo", systemImage: "clock.arrow.circlepath",
                                       description: Text("Settings you change in Tweaks and Privacy appear here with their original values."))
                    .plainPage()
            } else {
                Form {
                    Section("Changed settings") {
                        ForEach(changed) { setting in
                            HStack {
                                RowLabel(title: setting.title, detail: setting.detail)
                                Spacer()
                                Button("Undo") { model.undo([setting]) }
                            }
                        }
                    }
                    .disabled(!model.busySettings.isEmpty)
                }
                .craftForm()
            }
        }
        .toolbar {
            Button("Undo all", systemImage: "arrow.uturn.backward") { model.undo(changed) }
                .labelStyle(.titleAndIcon)
                .disabled(changed.isEmpty || !model.busySettings.isEmpty)
        }
    }
}
