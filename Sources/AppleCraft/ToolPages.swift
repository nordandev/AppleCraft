// Made by Nordan
import AppleCraftCore
import SwiftUI

struct StartupPage: View {
    @Environment(Model.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            Section {
                HStack {
                    RowLabel(title: "Login items", detail: "macOS keeps the apps that open at login in System Settings.", monospaced: false)
                    Spacer()
                    Button("Open System Settings") {
                        openURL(URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension")!)
                    }
                }
            }
            if let items = model.startup {
                if items.isEmpty {
                    Section { Text("No other app has installed a startup service.").foregroundStyle(.secondary) }
                }
                ForEach(StartupItem.Scope.allCases) { scope in
                    let group = items.filter { $0.scope == scope }
                    if !group.isEmpty {
                        Section {
                            ForEach(group) { item in
                                SwitchRow(title: item.label, detail: item.program,
                                          isOn: Binding(get: { item.enabled }, set: { model.set(item, enabled: $0) }))
                                    .disabled(!item.canChange)
                            }
                        } header: {
                            Text(scope.rawValue)
                        } footer: {
                            if scope == .system { Text("Changing these needs an administrator, so AppleCraft only lists them.") }
                        }
                    }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        .craftForm()
        .task { await model.loadStartup() }
    }
}

struct BatteryPage: View {
    @Environment(\.openURL) private var openURL
    @State private var battery: Battery?
    @State private var loaded = false
    /// `nil` when macOS does not let AppleCraft read it.
    @State private var limit: ChargeLimit.State?

    var body: some View {
        Group {
            if let battery {
                Form {
                    Section("Now") {
                        LabeledContent("Charge", value: Double(battery.charge) / 100, format: .percent)
                        LabeledContent("Power source", value: battery.charging ? "Charging" : battery.pluggedIn ? "Adapter, not charging" : "Battery")
                        LabeledContent("Power", value: "\(battery.watts.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)))) W")
                            .help("Below zero the battery is discharging.")
                        if let celsius = battery.celsius {
                            LabeledContent("Temperature", value: Measurement(value: celsius, unit: UnitTemperature.celsius)
                                .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1)))))
                        }
                    }
                    Section("Condition") {
                        if let health = battery.health {
                            LabeledContent("Health", value: health, format: .percent.precision(.fractionLength(0)))
                        }
                        LabeledContent("Full charge", value: "\(battery.capacity.formatted()) of \(battery.design.formatted()) mAh")
                        LabeledContent("Charge cycles", value: battery.cycles, format: .number)
                    }
                    Section("Charging") {
                        if let limit {
                            ChargeLimitRow(state: limit) { self.limit = $0 }
                        } else {
                            HStack {
                                RowLabel(title: "Charge limit", detail: "macOS can stop charging between 80% and 100%.", monospaced: false)
                                Spacer()
                                Button("Open Battery settings") {
                                    openURL(URL(string: "x-apple.systempreferences:com.apple.Battery-Settings.extension")!)
                                }
                            }
                        }
                    }
                }
                .craftForm()
            } else if loaded {
                ContentUnavailableView("This Mac has no battery", systemImage: "battery.0percent",
                                       description: Text("Battery readings appear on a MacBook."))
                    .plainPage()
            } else {
                ProgressView().plainPage()
            }
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.craftBase)
        .task {
            limit = try? await AppleCraft.background { try ChargeLimit.read() }
            // Fresh readings while the page is open.
            while !Task.isCancelled {
                battery = try? await AppleCraft.background { Battery.read() }
                loaded = true
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }
}

/// The limit macOS keeps, set when the slider is let go.
private struct ChargeLimitRow: View {
    @Environment(Model.self) private var model
    let state: ChargeLimit.State
    let changed: (ChargeLimit.State) -> Void
    /// The value while the slider moves.
    @State private var value: Double?

    var body: some View {
        let choices = state.choices
        let step = choices.count > 1 ? Double(choices[1] - choices[0]) : 5
        let shown = value ?? Double(state.limit)
        HStack(spacing: 12) {
            RowLabel(title: "Charge limit", detail: "macOS stops charging here. 100% means no limit.", monospaced: false)
            Spacer()
            Slider(value: Binding(get: { shown }, set: { value = $0 }),
                   in: Double(choices.first ?? 80)...Double(choices.last ?? 100), step: step) {
                Text("Charge limit")
            } onEditingChanged: { editing in
                if !editing, let value { apply(Int(value)) }
            }
            .labelsHidden()
            .tint(.craftAccent)
            .frame(width: 180)
            Text("\(Int(shown))%").monospacedDigit().frame(width: 44, alignment: .trailing)
        }
    }

    private func apply(_ limit: Int) {
        Task {
            if limit != state.limit {
                do {
                    try await AppleCraft.background { try ChargeLimit.set(limit) }
                } catch {
                    model.problem = error.localizedDescription
                }
            }
            if let state = try? await AppleCraft.background({ try ChargeLimit.read() }) { changed(state) }
            value = nil
        }
    }
}

struct CleanupPage: View {
    @Environment(Model.self) private var model

    var body: some View {
        @Bindable var model = model
        let junk = model.junk ?? []
        let selected = junk.filter { model.selectedJunk.contains($0.url) }
        Group {
            if model.junk == nil {
                ProgressView("Measuring caches and logs").plainPage()
            } else if junk.isEmpty {
                ContentUnavailableView("Nothing to clean", systemImage: "sparkles",
                                       description: Text("Caches and logs over 1 MB appear here."))
                    .plainPage()
            } else {
                Form {
                    ForEach(Junk.Kind.allCases) { kind in
                        let group = junk.filter { $0.kind == kind }
                        if !group.isEmpty {
                            Section(kind.rawValue) {
                                ForEach(group) { item in
                                    CheckRow(title: item.name, isOn: Binding(
                                        get: { model.selectedJunk.contains(item.url) },
                                        set: { if $0 { model.selectedJunk.insert(item.url) } else { model.selectedJunk.remove(item.url) } }
                                    )) {
                                        Text(item.name)
                                    } trailing: {
                                        Text(item.size.fileSize).foregroundStyle(.secondary).monospacedDigit()
                                    }
                                }
                            }
                        }
                    }
                }
                .craftForm()
                .actionBar(shown: !selected.isEmpty) {
                    Text("\(selected.reduce(0) { $0 + $1.size }.fileSize) selected")
                    Text("Quit the apps first. Empty the Trash to free the space.").foregroundStyle(.secondary).lineLimit(1)
                    Spacer()
                    Button("Move to Trash") { model.clean() }.buttonStyle(.craftProminent)
                }
                .disabled(model.cleaning)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.craftBase)
        .task { await model.loadJunk() }
        .toolbar {
            Button("Scan again", systemImage: "arrow.clockwise") { Task { await model.loadJunk() } }
                .disabled(model.junk == nil)
        }
    }
}

struct SettingsView: View {
    @Environment(Model.self) private var model
    @AppStorage("appearance") private var appearance = Appearance.system
    @AppStorage("updates") private var updates = UpdateMode.notify
    @State private var confirms = false
    @State private var checking = false

    var body: some View {
        Form {
            Picker("Appearance", selection: $appearance) {
                ForEach(Appearance.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development")
            Picker("Updates", selection: $updates) {
                ForEach(UpdateMode.allCases) { Text($0.title).tag($0) }
            }
            LabeledContent {
                Button("Check now") {
                    checking = true
                    Task {
                        await model.checkForUpdate(reporting: true)
                        checking = false
                    }
                }
                .disabled(checking)
            } label: {
                Text("New versions")
                if let status = model.updateStatus { Text(status) }
            }
            LabeledContent("Saved data") {
                Button("Remove and quit", role: .destructive) { confirms = true }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize()
        .confirmationDialog("Remove everything AppleCraft saved?", isPresented: $confirms) {
            Button("Remove and quit", role: .destructive) { model.removeSavedData() }
        } message: {
            Text("Settings you changed stay as they are, but History can no longer undo them. To put them back, use Undo all first.")
        }
    }
}
