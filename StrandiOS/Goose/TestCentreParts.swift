import SwiftUI
import StrandDesign

// MARK: - Test Centre: the pieces both pages are built from

/// Redraws only its own content when `source` changes, so a page can hold the live state without
/// redrawing on every heartbeat.
struct TestCentreWatching<Source: ObservableObject, Content: View>: View {
    @ObservedObject var source: Source
    @ViewBuilder let content: () -> Content

    init(_ source: Source, @ViewBuilder content: @escaping () -> Content) {
        self.source = source
        self.content = content
    }

    var body: some View { content() }
}

/// Rows stacked into one rounded block with a thin gap between them.
struct TestCentreGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 3) { content() }
            .clipShape(RoundedRectangle(cornerRadius: GooseStyle.blockRadius, style: .continuous))
    }
}

/// A row's name and the line under it.
struct TestCentreWords: View {
    let title: LocalizedStringKey
    let note: Text?

    init(_ title: LocalizedStringKey, _ note: Text? = nil) {
        self.title = title
        self.note = note
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            if let note { note.font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary) }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// A row's padding, height and fill inside a `TestCentreGroup`.
    func testCentreRow(_ hue: GooseHue = .plain) -> some View {
        padding(.horizontal, NoopMetrics.space4)
            .padding(.vertical, NoopMetrics.space3)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(hue.pale)
            .contentShape(Rectangle())
    }
}

/// A switch with its words. As a row in a group it lights up while it is on.
struct TestCentreSwitch: View {
    let title: LocalizedStringKey
    let note: Text?
    @Binding var isOn: Bool

    init(_ title: LocalizedStringKey, _ note: Text? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.note = note
        _isOn = isOn
    }

    var body: some View {
        Toggle(isOn: $isOn) { TestCentreWords(title, note) }
            .toggleStyle(.switch)
            .tint(GooseHue.charge.solid)
            .frame(minHeight: GooseStyle.minHitTarget)
    }
}

/// A row that does something when tapped: a round icon, words, and what `trailing` shows.
struct TestCentreRowLabel<Trailing: View>: View {
    let symbol: String
    let title: LocalizedStringKey
    let note: Text?
    let hue: GooseHue
    let trailing: Trailing

    init(_ symbol: String, _ title: LocalizedStringKey, _ note: Text? = nil, hue: GooseHue = .plain,
         @ViewBuilder trailing: () -> Trailing) {
        self.symbol = symbol
        self.title = title
        self.note = note
        self.hue = hue
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: NoopMetrics.space3) {
            TestCentreIcon(symbol: symbol, hue: hue)
            TestCentreWords(title, note)
            trailing
        }
        .testCentreRow(hue)
    }
}

extension TestCentreRowLabel where Trailing == TestCentreChevron {
    init(_ symbol: String, _ title: LocalizedStringKey, _ note: Text? = nil, hue: GooseHue = .plain) {
        self.init(symbol, title, note, hue: hue) { TestCentreChevron() }
    }
}

struct TestCentreChevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.system(.subheadline, weight: .bold))
            .foregroundStyle(StrandPalette.textPrimary).accessibilityHidden(true)
    }
}

/// Quiet grey for something that is off, solid colour for something that is on.
struct TestCentreIcon: View {
    let symbol: String
    let hue: GooseHue

    var body: some View {
        if hue == .plain {
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                .foregroundStyle(StrandPalette.textPrimary)
                .frame(width: 44, height: 44)
                .background(GooseStyle.track, in: Circle())
                .accessibilityHidden(true)
        } else {
            GooseSpot(symbol, hue: hue, size: 44)
        }
    }
}

/// Every button here. It fades while it is disabled, so a control that cannot act never looks live.
struct TestCentrePill: ButtonStyle {
    enum Fill { case ink, onWhite, onHue }
    var fill: Fill = .ink
    var wide = false
    var height: CGFloat = GooseStyle.minHitTarget
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(GooseStyle.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(fill == .ink ? StrandPalette.surfaceRaised : StrandPalette.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .frame(maxWidth: wide ? .infinity : nil, minHeight: height)
            .background(background, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .contentShape(Capsule())
    }

    private var background: Color {
        switch fill {
        case .ink: return StrandPalette.textPrimary
        case .onWhite: return GooseStyle.track
        case .onHue: return GooseStyle.trackOnHue
        }
    }
}

/// Copies something and says so for a moment.
struct TestCentreCopy: View {
    let title: LocalizedStringKey
    var fill: TestCentrePill.Fill = .onWhite
    let copy: () -> Void
    @State private var copied = 0

    var body: some View {
        Button { copy(); copied += 1 } label: {
            copied > 0 ? Text("Copied") : Text(title)
        }
        .buttonStyle(TestCentrePill(fill: fill))
        .task(id: copied) {
            guard copied > 0 else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { copied = 0 }
        }
    }
}

/// One choice out of a few, as pills in a track.
struct TestCentreChoice<Value: Hashable>: View {
    let label: LocalizedStringKey
    let options: [(value: Value, name: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let on = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.name).font(GooseStyle.button)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .foregroundStyle(on ? StrandPalette.surfaceRaised : StrandPalette.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: GooseStyle.minHitTarget)
                        .background(on ? StrandPalette.textPrimary : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(GooseStyle.trackOnHue, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// Side by side, or stacked when the reader's text is too big for that.
struct TestCentreSplit<Content: View>: View {
    var spacing: CGFloat = NoopMetrics.space2
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: .center, spacing: spacing))
        layout { content() }
    }
}

/// The quiet line under a block.
struct TestCentreNote: View {
    let text: Text
    init(_ text: Text) { self.text = text }

    var body: some View {
        text.font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
    }
}
