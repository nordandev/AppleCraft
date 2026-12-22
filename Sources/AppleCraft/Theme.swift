// Made by Nordan
import SwiftUI

extension Color {
    private init(light: Int, dark: Int) {
        func color(_ hex: Int) -> NSColor {
            NSColor(srgbRed: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, alpha: 1)
        }
        let (light, dark) = (color(light), color(dark))
        self.init(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light })
    }

    /// Graphite in the dark, white in the light.
    static let craftBase = Color(light: 0xFFFFFF, dark: 0x1B1C1F)
    static let craftCard = Color(light: 0xF4F4F6, dark: 0x26272B)
    /// The third color: switches, checks, the Beta badge and the main action.
    static let craftAccent = Color(light: 0x647400, dark: 0xD0E33C)
    /// Text on the accent.
    static let craftOnAccent = Color(light: 0xFFFFFF, dark: 0x1B1C1F)
}

struct BetaBadge: View {
    /// Increased on a selected sidebar row.
    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        let color = prominence == .increased ? Color.white : Color.craftAccent
        Text("Beta")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(color.opacity(0.18), in: .capsule)
    }
}

/// A row with a switch, centered next to its two lines of text.
struct SwitchRow: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 10) {
            RowLabel(title: title, detail: detail)
            Spacer()
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(.craftAccent)
        }
    }
}

/// A row with a checkbox. A click anywhere on the row checks or clears it,
/// the keyboard and VoiceOver use the checkbox itself.
struct CheckRow<Content: View, Trailing: View>: View {
    let title: String
    @Binding var isOn: Bool
    @ViewBuilder var content: Content
    @ViewBuilder var trailing: Trailing
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 10) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.checkbox)
                .tint(.craftAccent)
            content
            Spacer()
            trailing
        }
        .contentShape(.rect)
        .onTapGesture { if isEnabled { isOn.toggle() } }
    }
}

/// The main action of a page.
struct ProminentButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) { configuration.label }
            .buttonStyle(.glassProminent)
            .tint(.craftAccent)
            .foregroundStyle(Color.craftOnAccent)
    }
}

extension PrimitiveButtonStyle where Self == ProminentButtonStyle {
    static var craftProminent: ProminentButtonStyle { ProminentButtonStyle() }
}

/// Title with a line of technical detail under it.
struct RowLabel: View {
    let title: String
    let detail: String
    var monospaced = true

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail)
                .font(monospaced ? .caption.monospaced() : .caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}

extension View {
    /// Cards on the graphite or white page.
    func craftForm() -> some View {
        formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(Color.craftBase)
    }

    /// A page without a scroll view. Over one the toolbar draws its own band, so it is hidden.
    func plainPage() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.craftBase)
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
    }

    /// A glass bar that floats over the end of the page.
    func actionBar(shown: Bool, @ViewBuilder _ content: @escaping () -> some View) -> some View {
        safeAreaInset(edge: .bottom) {
            if shown {
                // Plain bordered buttons by default: glass on glass looks cloudy.
                HStack(spacing: 10) { content() }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .padding(.leading, 20)
                    .padding(.trailing, 8)
                    .padding(.vertical, 8)
                    .glassEffect(.regular, in: .capsule)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0), value: shown)
    }
}

extension Int64 {
    var fileSize: String { formatted(.byteCount(style: .file)) }
}
