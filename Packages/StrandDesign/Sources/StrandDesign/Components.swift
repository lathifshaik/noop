import SwiftUI

// MARK: - The locked component system
//
// Every screen composes ONLY these. Fixed dimensions + one spacing scale guarantee
// the uniform, instrument-grade look from the reference. Do not invent ad-hoc cards.

public enum NoopMetrics {
    public static let cardRadius: CGFloat = NoopVisualStyle.cardRadius
    public static let cardPadding: CGFloat = NoopVisualStyle.cardPadding
    public static let gap: CGFloat = NoopVisualStyle.itemGap
    public static let sectionGap: CGFloat = NoopVisualStyle.sectionGap
    public static let screenPadding: CGFloat = NoopVisualStyle.pagePadding
    public static let tileHeight: CGFloat = 96   // Design Reset: tighter metric tile
    // Key Metrics grid: one fixed height every tile snaps to, so a sparkline-and-caption tile and a
    // plain value tile read the same. maxHeight: .infinity can't equalise them inside a LazyVGrid (the
    // grid only offers a cell its content height, so there's nothing for the shorter tile to grow into),
    // so we pin a single height that clears the tallest layout (value + inline sparkline + caption).
    public static let keyMetricTileHeight: CGFloat = 122
    public static let chartHeight: CGFloat = 220
    /// Minimum macOS detail-sheet footprint for a scrollable editor/history surface.
    public static let detailSheetMinWidth: CGFloat = 520
    public static let detailSheetMinHeight: CGFloat = 620
    /// Canonical compact provenance-chip height; shared with overlays that align the chip to a border.
    #if os(iOS)
    public static let sourceBadgeHeight: CGFloat = 24
    #else
    public static let sourceBadgeHeight: CGFloat = 18
    #endif
    public static let hypnogramBandMinThickness: CGFloat = 14  // floor so short stages read as bars, not ticks
    public static let tabBarClearance: CGFloat = 76  // iOS: extra bottom scroll room so the last card clears the floating tab bar
    /// Canonical diameter for compact circular controls in dense header chrome.
    public static let compactControlSize: CGFloat = 36
    /// Expanded width of the compact charge-to-sync status capsule.
    public static let syncIndicatorExpandedWidth: CGFloat = 108
    /// Optical space between the sync ring and its transient label.
    public static let syncIndicatorLabelSpacing: CGFloat = 5
    /// Smallest readable scale for long localized labels inside the sync capsule.
    public static let syncIndicatorMinimumLabelScale: CGFloat = 0.72
    /// Even inset around the sync control before applying exact-bounds Liquid Glass, matching the inset
    /// the system's `.small` glass chrome gives the sibling header circles. Equal on both axes so the
    /// compact state stays circular.
    public static let syncIndicatorGlassPadding: CGFloat = 5
    /// Inset for the indicator's ring in BOTH states — the battery arc and the sync spinner share one
    /// radius, so the morph changes colour and sweep without the circle also resizing. Two different
    /// radii read as two different controls swapping places rather than one control changing state.
    public static let syncIndicatorArcInset: CGFloat = 2.5
    /// Width of the soft fade where long header text passes beneath trailing controls.
    public static let headerTextFadeWidth: CGFloat = 48
    /// Starting guess for the trailing footprint a header control row occupies, used ONLY until the host
    /// has measured its own cluster (see `headerTrailingControlFadeMask(reserving:)`). Four compact
    /// controls plus their gaps and the sync control's glass inset — deliberately not a fixed budget,
    /// because a cluster that gains a control must not silently start mis-fading the title beside it.
    public static let headerControlReserveWidth: CGFloat = 168

    // MARK: Standardised spacing scale (the ONE source of truth for margins)
    //
    // A 4pt-based ramp. Reach for these instead of literal numbers so every gap,
    // inset and margin lines up to the same grid. Note `cardPadding` (16) above is
    // the same value as `space4` — kept as a named alias for the existing call sites.
    public static let space1:  CGFloat = 4
    /// Optical separation for paired labels; structural layout still follows the 4-point ramp.
    public static let spaceHalf: CGFloat = 2
    public static let space2:  CGFloat = 8
    public static let space3:  CGFloat = 12
    public static let space4:  CGFloat = 16
    public static let space5:  CGFloat = 20
    public static let space6:  CGFloat = 24
    public static let space8:  CGFloat = 32
    public static let space10: CGFloat = 40

    // MARK: Named layout constants — the canonical margins/heights screens compose with.
    /// Horizontal page margin (the gutter on the left/right edge of a screen). Use via `.screenPadding()`.
    public static let screenHPadding: CGFloat = NoopVisualStyle.pagePadding
    /// Vertical gap between top-level page sections.
    public static let sectionSpacing: CGFloat = NoopVisualStyle.sectionGap
    /// Interior padding inside a card's content (matches `cardPadding`).
    public static let cardInnerPadding: CGFloat = 16
    /// Vertical gap between stacked elements INSIDE a card.
    public static let cardInnerSpacing: CGFloat = 12
    /// Vertical gap between rows in a list-style card.
    public static let rowSpacing: CGFloat = 10
    /// Standard interactive-control height (buttons, fields, segmented controls).
    public static let controlHeight: CGFloat = 48
    /// Standard one-pixel edge used by cards and compact controls.
    public static let hairlineWidth: CGFloat = 1
    /// Profile form dimensions shared by avatar and numeric controls.
    public static let profileAvatarDiameter: CGFloat = 44
    public static let formValueColumnWidth: CGFloat = 48
    public static let formWideValueColumnWidth: CGFloat = 64
    /// Compact metadata and explanatory-footer heights.
    public static let compactMetadataMinHeight: CGFloat = 24
    public static let compactHintMinHeight: CGFloat = 18
    /// Canonical thickness for compact horizontal indicator tracks.
    public static let indicatorTrackHeight: CGFloat = 8
    /// Fully-rounded corner radius — pills, chips, capsule buttons.
    public static let pillRadius: CGFloat = NoopVisualStyle.pillRadius
    /// Minimum desktop size for a navigation-based customization sheet.
    public static let editorSheetMinWidth: CGFloat = 440
    public static let editorSheetMinHeight: CGFloat = 600
}

// MARK: - Screen padding

public extension View {
    /// Apply the canonical horizontal page gutter (`NoopMetrics.screenHPadding`). The single
    /// source of truth for left/right screen margins — use this instead of a literal padding so
    /// every screen lines up to the same edge.
    func screenPadding() -> some View {
        self.padding(.horizontal, NoopMetrics.screenHPadding)
    }
}

// MARK: - iOS sheet presentation idiom

#if os(iOS)
public extension View {
    /// The house iOS sheet idiom: the drag indicator (the touch affordance that says
    /// "swipe to dismiss") plus detents. macOS sheets are free-floating windows and must
    /// NOT receive this, so the helper is iOS-only and call sites stay shared via #if.
    /// `largeFirst == false` opens at .medium with .large reachable by dragging up (short
    /// forms); `true` opens full-height (long scrolls).
    func noopSheetPresentation(largeFirst: Bool) -> some View {
        self
            .presentationDragIndicator(.visible)
            .presentationDetents(largeFirst ? [.large] : [.medium, .large])
    }
}
#endif

// MARK: - Surface

/// The one card surface — now the Bevel frosted card. PUBLIC API is unchanged
/// (padding + content); an optional `tint` was ADDED (defaulted) so callers can opt
/// into a per-domain accent wash without breaking existing call sites.
public struct NoopCard<Content: View>: View {
    private let padding: CGFloat
    private let tint: Color?
    @ViewBuilder private let content: () -> Content
    #if os(macOS)
    @State private var hover = false
    #endif
    public init(padding: CGFloat = NoopMetrics.cardPadding, tint: Color? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding; self.tint = tint; self.content = content
    }
    public var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Hover chrome (fill + border + shadow) lives in the background so its animation is
            // scoped to the card surface ONLY. It must never animate the content() subtree, or a
            // chart inside re-animates its line every time the cursor crosses the card. (#104)
            .background { cardSurface }
        #if os(macOS)
            .onHover { hover = $0 }
        #elseif os(iOS)
            .environment(\.gooseSurfaceHue, GooseHue.closest(to: tint))
        #endif
    }

    // Touch can't hover, so iOS renders only the static resting frosted surface — no
    // hover @State, no .onHover tracking, no .animation node. That trims the modifier
    // count on every card, which multiplies across long scrolling lists. macOS adds the
    // hover emphasis border on top (with the #104 animation scoping) unchanged.
    @ViewBuilder private var cardSurface: some View {
        let shape = RoundedRectangle(cornerRadius: NoopMetrics.cardRadius, style: .continuous)
        #if os(macOS)
        FrostedCardSurface(tint: tint, cornerRadius: NoopMetrics.cardRadius)
            .overlay(
                shape.strokeBorder(StrandPalette.hairlineStrong, lineWidth: 1).opacity(hover ? 1 : 0)
            )
            .animation(.easeOut(duration: 0.16), value: hover)
        #else
        FrostedCardSurface(tint: tint, cornerRadius: NoopMetrics.cardRadius)
        #endif
    }
}

// MARK: - Section header

public struct SectionHeader: View {
    let overline: LocalizedStringKey?; let title: LocalizedStringKey; let trailing: String?
    public init(_ title: LocalizedStringKey, overline: LocalizedStringKey? = nil, trailing: String? = nil) {
        self.title = title; self.overline = overline; self.trailing = trailing
    }
    #if os(iOS)
    /// The quiet line at the right: the caller's note, else the small label the Mac prints above the title.
    private var note: Text? {
        switch (overline, trailing) {
        case let (over?, note?): return Text(over) + Text(verbatim: " · \(note)")
        case let (over?, nil):   return Text(over)
        case let (nil, note?):   return Text(note)
        case (nil, nil):         return nil
        }
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: NoopMetrics.space2) {
            Text(title).font(GooseStyle.sectionTitle).foregroundStyle(StrandPalette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let note {
                note.font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2).minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, NoopMetrics.space1)
        .padding(.top, NoopMetrics.space2)
    }
    #else
    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                if let overline { Text(overline).strandOverline() }
                Text(title).font(StrandFont.title2).foregroundStyle(StrandPalette.textPrimary)
            }
            Spacer()
            if let trailing {
                Text(trailing).font(StrandFont.footnote).foregroundStyle(StrandPalette.textSecondary)
            }
        }
    }
    #endif
}

// MARK: - Metric tile (UNIFORM fixed height)

public struct StatTile<Accessory: View>: View {
    let label: LocalizedStringKey, value: String
    var caption: String? = nil
    var accent: Color = StrandPalette.textPrimary
    var delta: String? = nil
    var deltaColor: Color = StrandPalette.textTertiary
    var sparkline: [Double]? = nil
    var sparkColor: Color = StrandPalette.accent
    /// An optional trailing accessory laid out INLINE in the header row beside the label (e.g. a small
    /// ⓘ that opens a scoring guide). Inline placement — not a corner overlay — so it can never sit on
    /// top of the value, sparkline or trend chip on a narrow tile (#495). Defaults to nothing.
    @ViewBuilder var accessory: () -> Accessory

    public init(label: LocalizedStringKey, value: String, caption: String? = nil,
                accent: Color = StrandPalette.textPrimary, delta: String? = nil,
                deltaColor: Color = StrandPalette.textTertiary,
                sparkline: [Double]? = nil, sparkColor: Color = StrandPalette.accent,
                @ViewBuilder accessory: @escaping () -> Accessory) {
        self.label = label; self.value = value; self.caption = caption; self.accent = accent
        self.delta = delta; self.deltaColor = deltaColor; self.sparkline = sparkline; self.sparkColor = sparkColor
        self.accessory = accessory
    }

    #if os(iOS)
    /// The block's colour: the value's own colour, else the little graph's.
    private var hue: GooseHue {
        let own = GooseHue.closest(to: accent)
        return own == .plain && (sparkline?.count ?? 0) > 1 ? GooseHue.closest(to: sparkColor) : own
    }

    public var body: some View {
        let parts = GooseReadout.split(value)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: NoopMetrics.space1) {
                Text(label).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                    .lineLimit(2).minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                accessory()
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                GooseNumber(parts.number, unit: parts.unit, font: GooseStyle.tileNumber)
                Spacer(minLength: 0)
                if let delta { TrendChip(text: delta, color: deltaColor) }
            }
            Spacer(minLength: NoopMetrics.space1)
            if let sparkline, sparkline.count > 1 {
                GooseMiniBars(sparkline.map { $0 }, hue: hue)
            }
            if let caption {
                Text(caption).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .padding(.top, NoopMetrics.space1)
            }
        }
        .environment(\.gooseSurfaceHue, hue)
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: NoopMetrics.tileHeight, maxHeight: .infinity, alignment: .topLeading)
        .background(hue.pale, in: RoundedRectangle(cornerRadius: GooseStyle.readingRadius, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: GooseStyle.readingRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
    #else
    public var body: some View {
        // The tile borrows its accent as a faint card wash, so each metric tile reads as
        // part of its colour world while staying legible on the deep blue-black.
        NoopCard(padding: 14, tint: accent) {
            VStack(alignment: .leading, spacing: 0) {
                // Header row: the metric label, and (right-aligned) the optional accessory laid out in
                // flow so it reserves its own space rather than floating over the value below (#495).
                HStack(alignment: .top, spacing: 4) {
                    Text(label).strandOverline()
                    Spacer(minLength: 0)
                    accessory()
                }
                Spacer(minLength: 4)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(value).font(StrandFont.number(26)).foregroundStyle(accent).lineLimit(1).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    // Trend chip — the delta as a tinted pill with a direction arrow.
                    if let delta { TrendChip(text: delta, color: deltaColor) }
                }
                // Sparkline isn't available on watchOS (it relies on chart-hover helpers); the watch
                // doesn't use StatTile, but guard the reference so the file still compiles there.
                #if !os(watchOS)
                if let sparkline, sparkline.count > 1 {
                    Sparkline(values: sparkline, gradient: Gradient(colors: [sparkColor.opacity(0.5), sparkColor]))
                        .frame(height: 22).padding(.top, 4)
                        .accessibilityHidden(true)
                }
                #endif
                if let caption {
                    Text(caption).font(StrandFont.footnote).foregroundStyle(StrandPalette.textTertiary).lineLimit(1)
                        .padding(.top, 2)
                }
            }
        }
        // A FLOOR, not a fixed height: a sparkline tile's content exceeds the 96pt base and must be
        // allowed to grow rather than clip. maxHeight: .infinity lets a caller that DOES hand this tile a
        // bounded height (e.g. the Key Metrics grid pins every cell to NoopMetrics.keyMetricTileHeight)
        // stretch it to fill; in an unbounded parent it resolves to the content's own height, unchanged.
        // Note: inside a LazyVGrid the cell only offers content height, so equal heights come from the
        // caller pinning a fixed height, not from maxHeight: .infinity alone.
        .frame(minHeight: NoopMetrics.tileHeight, maxHeight: .infinity)
        // One VoiceOver stop per tile (label, value, caption, delta) instead of up
        // to four fragmented stops; the decorative sparkline is hidden above.
        .accessibilityElement(children: .combine)
    }
    #endif
}

/// Splits a ready-made reading such as "52 bpm" or "97%" so the unit can be drawn small.
/// A compound reading ("7h 42m", "12 / 20") has digits after the first gap and stays whole.
public enum GooseReadout {
    public static func split(_ text: String) -> (number: String, unit: String?) {
        guard let end = text.lastIndex(where: \.isNumber) else { return (text, nil) }
        let cut = text.index(after: end)
        let number = String(text[..<cut]), unit = text[cut...].trimmingCharacters(in: .whitespaces)
        guard !unit.isEmpty, !number.contains(where: { $0.isLetter || $0.isWhitespace }) else { return (text, nil) }
        return (number, unit)
    }
}

// Backward-compatible convenience: a StatTile with NO accessory (the common case) — every existing
// call site keeps working unchanged, and the type defaults `Accessory` to `EmptyView`.
public extension StatTile where Accessory == EmptyView {
    init(label: LocalizedStringKey, value: String, caption: String? = nil,
         accent: Color = StrandPalette.textPrimary, delta: String? = nil,
         deltaColor: Color = StrandPalette.textTertiary,
         sparkline: [Double]? = nil, sparkColor: Color = StrandPalette.accent) {
        self.init(label: label, value: value, caption: caption, accent: accent, delta: delta,
                  deltaColor: deltaColor, sparkline: sparkline, sparkColor: sparkColor,
                  accessory: { EmptyView() })
    }
}

// MARK: - Trend chip — a small tinted delta pill with a direction arrow.

/// A compact trend pill: an up/down/flat arrow + the delta text, tinted to `color`.
/// Inferred direction comes from a leading +/− in the text (else flat). Sits in the
/// corner of a StatTile or beside a metric value.
public struct TrendChip: View {
    let text: String
    var color: Color = StrandPalette.textTertiary
    public init(text: String, color: Color = StrandPalette.textTertiary) {
        self.text = text; self.color = color
    }
    private var symbol: String? {
        let t = text.trimmingCharacters(in: .whitespaces)
        if t.hasPrefix("+") || t.hasPrefix("▲") || t.lowercased().hasPrefix("up") { return "arrow.up.right" }
        if t.hasPrefix("-") || t.hasPrefix("−") || t.hasPrefix("▼") || t.lowercased().hasPrefix("down") { return "arrow.down.right" }
        // No sign → a plain magnitude (e.g. a workout's "874 kcal"), not a trend: show NO direction
        // glyph. Previously this fell to "minus", whose leading dash read as a negative ("-874 kcal" — #41).
        return nil
    }
    #if os(iOS)
    @Environment(\.gooseSurfaceHue) private var surface
    #endif
    public var body: some View {
        #if os(iOS)
        HStack(spacing: 3) {
            if let symbol { Image(systemName: symbol).font(GooseStyle.noteStrong).imageScale(.small) }
            Text(text).font(GooseStyle.noteStrong).monospacedDigit().lineLimit(1)
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(GooseHue.closest(to: color).chipFill(on: surface), in: Capsule())
        .accessibilityHidden(true)
        #else
        HStack(spacing: 3) {
            if let symbol { Image(systemName: symbol).font(.system(size: 8, weight: .bold)) }
            // One line, always: a long chip (e.g. a workout's kcal) truncates rather than wraps, so
            // the pill never grows a tile past its floor. Matches Android's unconditional ellipsize (#934).
            Text(text).font(StrandFont.captionNumber).lineLimit(1)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background(color.opacity(0.14), in: Capsule(style: .continuous))
        .accessibilityHidden(true)
        #endif
    }
}

// MARK: - Chart card (UNIFORM: header + fixed chart body + footer)

public struct ChartCard<ChartBody: View, Footer: View>: View {
    let title: LocalizedStringKey
    var subtitle: String? = nil
    var trailing: String? = nil
    var height: CGFloat = NoopMetrics.chartHeight
    var tint: Color? = nil
    @ViewBuilder let chart: () -> ChartBody
    @ViewBuilder let footer: () -> Footer

    public init(title: LocalizedStringKey, subtitle: String? = nil, trailing: String? = nil,
                height: CGFloat = NoopMetrics.chartHeight, tint: Color? = nil,
                @ViewBuilder chart: @escaping () -> ChartBody,
                @ViewBuilder footer: @escaping () -> Footer = { EmptyView() }) {
        self.title = title; self.subtitle = subtitle; self.trailing = trailing
        self.height = height; self.tint = tint; self.chart = chart; self.footer = footer
    }

    #if os(iOS)
    public var body: some View {
        NoopCard(padding: GooseStyle.blockPadding, tint: tint) {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        if let subtitle {
                            Text(subtitle).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                        }
                    }
                    Spacer(minLength: NoopMetrics.space2)
                    if let trailing {
                        let parts = GooseReadout.split(trailing)
                        GooseNumber(parts.number, unit: parts.unit, font: GooseStyle.factNumber)
                    }
                }
                chart().frame(height: height)
                let f = footer()
                if !(f is EmptyView) { f }
            }
        }
    }
    #else
    public var body: some View {
        NoopCard(tint: tint) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).strandOverline()
                        if let subtitle { Text(subtitle).font(StrandFont.footnote).foregroundStyle(StrandPalette.textTertiary) }
                    }
                    Spacer()
                    if let trailing { Text(trailing).font(StrandFont.bodyNumber).foregroundStyle(StrandPalette.textPrimary) }
                }
                chart().frame(height: height)
                let f = footer()
                if !(f is EmptyView) {
                    Divider().overlay(StrandPalette.hairline)
                    f
                }
            }
        }
    }
    #endif
}

/// A footer row of small "label / value" stats for ChartCard.
public struct ChartFooter: View {
    let items: [(LocalizedStringKey, String)]
    public init(_ items: [(LocalizedStringKey, String)]) { self.items = items }
    #if os(iOS)
    @Environment(\.gooseSurfaceHue) private var surface
    #endif
    public var body: some View {
        #if os(iOS)
        HStack(spacing: NoopMetrics.space2) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                VStack(alignment: .leading, spacing: 2) {
                    Text(it.0).font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
                    Text(it.1).font(GooseStyle.rowNumber).monospacedDigit().foregroundStyle(StrandPalette.textPrimary)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 10).padding(.vertical, NoopMetrics.space2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(GooseHue.controlFill(on: surface),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        #else
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                VStack(alignment: .leading, spacing: 2) {
                    Text(it.0).labelCase().font(StrandFont.footnote).foregroundStyle(StrandPalette.textTertiary)
                    Text(it.1).font(StrandFont.captionNumber).foregroundStyle(StrandPalette.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        #endif
    }
}

// MARK: - Insight card

public struct InsightCard: View {
    let category: LocalizedStringKey, status: LocalizedStringKey, detail: LocalizedStringKey
    var statusColor: Color = StrandPalette.accent
    var tint: Color? = nil
    /// Extra trailing inset reserved on the overline + status rows so a caller's
    /// `.overlay(alignment: .topTrailing)` (greeting + state pill) doesn't run over the
    /// card's own title text on a narrow screen (#69). Defaults to 0 — no effect unless set.
    var titleTrailingInset: CGFloat = 0
    public init(category: LocalizedStringKey, status: LocalizedStringKey, detail: LocalizedStringKey, statusColor: Color = StrandPalette.accent, tint: Color? = nil, titleTrailingInset: CGFloat = 0) {
        self.category = category; self.status = status; self.detail = detail; self.statusColor = statusColor; self.tint = tint; self.titleTrailingInset = titleTrailingInset
    }
    public var body: some View {
        // Defaults the card wash to the status colour so the coaching card sits in the
        // same colour world as the score it summarises (e.g. gold for Charge). The
        // insight card reads a touch stronger than a tile: an explicit hue wash
        // (.14 → .04) + a matching .22 hue border on top of the frosted surface.
        let hue = tint ?? statusColor
        // Apple-flat: a plain flat card. Identity comes from the COLOURED status headline alone — no extra
        // hue-gradient wash, no border (so it reads identical to every other card on the page).
        return NoopCard(padding: 18, tint: hue) {
            VStack(alignment: .leading, spacing: 8) {
                Text(category).strandOverline()
                    .padding(.trailing, titleTrailingInset)
                #if os(iOS)
                // The block carries the status colour, so the words stay ink and readable.
                Text(status).font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, titleTrailingInset)
                #else
                Text(status).font(StrandFont.rounded(28, weight: .bold)).foregroundStyle(statusColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, titleTrailingInset)
                #endif
                Text(detail).font(StrandFont.subhead).foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Range control (the ONE segmented pill control, used everywhere)

public struct SegmentedPillControl<T: Hashable>: View {
    let items: [T]
    let label: (T) -> String
    /// When requested, keep the regular intrinsic control wherever it fits and fall back to
    /// equal-width segments inside the parent's available width on compact screens. This prevents
    /// long option sets from widening an entire page beyond the viewport while leaving the many
    /// shorter segmented controls byte-identical.
    let adaptsToAvailableWidth: Bool
    /// Per-segment availability (#943): a disabled segment stays visible (so users learn the
    /// option exists) but renders extra-dim and ignores taps; VoiceOver announces it dimmed.
    /// Defaults to everything enabled; ADDED additively, no existing call site touched.
    let isEnabled: (T) -> Bool
    let fillsAvailableWidth: Bool
    @Binding var selection: T
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(iOS)
    @Environment(\.gooseSurfaceHue) private var surface
    #endif
    public init(_ items: [T], selection: Binding<T>, adaptsToAvailableWidth: Bool = false,
                fillsAvailableWidth: Bool = false,
                label: @escaping (T) -> String) {
        self.init(items, selection: selection, adaptsToAvailableWidth: adaptsToAvailableWidth,
                  fillsAvailableWidth: fillsAvailableWidth,
                  isEnabled: { _ in true }, label: label)
    }
    public init(_ items: [T], selection: Binding<T>, adaptsToAvailableWidth: Bool = false,
                fillsAvailableWidth: Bool = false,
                isEnabled: @escaping (T) -> Bool,
                label: @escaping (T) -> String) {
        self.items = items
        self._selection = selection
        self.adaptsToAvailableWidth = adaptsToAvailableWidth
        self.fillsAvailableWidth = fillsAvailableWidth
        self.isEnabled = isEnabled
        self.label = label
    }
    #if os(iOS)
    @ViewBuilder
    public var body: some View {
        if dynamicTypeSize > .xLarge && !fillsAvailableWidth {
            ViewThatFits(in: .horizontal) {
                pills(equalWidth: false)
                ScrollView(.horizontal, showsIndicators: false) {
                    pills(equalWidth: false).fixedSize(horizontal: true, vertical: false)
                }
            }
        } else if fillsAvailableWidth || adaptsToAvailableWidth {
            pills(equalWidth: true)
        } else {
            ViewThatFits(in: .horizontal) {
                pills(equalWidth: false)
                pills(equalWidth: true)
            }
        }
    }

    /// One capsule track with a solid ink pill on the chosen segment. Each segment is the full 44 points tall.
    private func pills(equalWidth: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                let chosen = item == selection, enabled = isEnabled(item)
                Button {
                    guard selection != item else { return }
                    StrandHaptic.selection.play()
                    withAnimation(StrandMotion.interactive) { selection = item }
                } label: {
                    Text(label(item)).font(GooseStyle.label).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .foregroundStyle(chosen ? StrandPalette.surfaceRaised
                                                : StrandPalette.textPrimary.opacity(enabled ? 1 : 0.3))
                        .padding(.horizontal, equalWidth ? 3 : NoopMetrics.space3)
                        .frame(maxWidth: equalWidth ? .infinity : nil, minHeight: 36)
                        .background { if chosen { Capsule().fill(StrandPalette.textPrimary) } }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!enabled)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(.horizontal, 4)
        .background(GooseHue.controlFill(on: surface), in: Capsule())
    }
    #else
    @ViewBuilder
    public var body: some View {
        if fillsAvailableWidth {
            track(equalWidth: true)
        } else if adaptsToAvailableWidth {
            if dynamicTypeSize > .large {
                ScrollView(.horizontal, showsIndicators: false) {
                    track(equalWidth: false)
                        .fixedSize(horizontal: true, vertical: false)
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    track(equalWidth: false)
                    track(equalWidth: true)
                }
            }
        } else {
            track(equalWidth: false)
        }
    }

    private func track(equalWidth: Bool) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                let sel = item == selection
                let enabled = isEnabled(item)
                Button {
                    guard selection != item else { return }   // re-tapping the active segment stays silent
                    StrandHaptic.selection.play()
                    withAnimation(StrandMotion.interactive) { selection = item }
                } label: {
                    Text(label(item))
                        .font(StrandFont.captionNumber)
                        .lineLimit(equalWidth ? 1 : nil)
                        // Range selection stays deliberately neutral so the control works above charts
                        // from every metric colour world without borrowing their green/blue/amber tint.
                        // Disabled segments drop to a fainter tertiary so the lock reads at a glance.
                        .foregroundStyle(sel ? StrandPalette.textPrimary
                                             : StrandPalette.textTertiary.opacity(enabled ? 1 : 0.35))
                        // Fill the segment height so the selected pill has EQUAL margins to the track
                        // on every side. (The old compact pill inside a taller 44pt touch frame left
                        // more vertical margin than horizontal — it read as off-centre.)
                        .frame(minWidth: equalWidth ? nil : 26,
                               maxWidth: equalWidth ? .infinity : nil,
                               maxHeight: .infinity)
                        .padding(.horizontal, equalWidth ? NoopMetrics.space1 : 9)
                        .background {
                            if sel {
                                let selectedShape = RoundedRectangle(cornerRadius: 10, style: .continuous)
                                selectedShape
                                    .fill(
                                        LinearGradient(
                                            colors: [NoopVisualStyle.surfaceTop, NoopVisualStyle.surface],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .overlay(
                                        selectedShape.strokeBorder(
                                            NoopVisualStyle.borderHighlight.opacity(0.62),
                                            lineWidth: 0.75
                                        )
                                    )
                                    .shadow(color: .black.opacity(0.20), radius: 4, x: 0, y: 2)
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: equalWidth ? .infinity : nil)
                .frame(height: 32)   // segment height; the pill fills it for an even inset
                .disabled(!enabled)
                // Announce the active range to VoiceOver and give a non-colour cue.
                .accessibilityAddTraits(sel ? .isSelected : [])
            }
        }
        .padding(3)
        .frame(maxWidth: equalWidth ? .infinity : nil)
        .background {
            let trackShape = RoundedRectangle(cornerRadius: 13, style: .continuous)
            trackShape
                .fill(
                    LinearGradient(
                        colors: [NoopVisualStyle.inset, NoopVisualStyle.canvas.opacity(0.78)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    trackShape.strokeBorder(
                        LinearGradient(
                            colors: [NoopVisualStyle.borderHighlight.opacity(0.48), NoopVisualStyle.border],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.8
                    )
                )
        }
    }
    #endif
}

// MARK: - Badges

public struct SourceBadge: View {
    let text: LocalizedStringKey; var tint: Color = StrandPalette.accent
    public init(_ text: LocalizedStringKey, tint: Color = StrandPalette.accent) { self.text = text; self.tint = tint }
    #if os(iOS)
    @Environment(\.gooseSurfaceHue) private var surface

    public var body: some View {
        Text(text).font(GooseStyle.noteStrong).foregroundStyle(StrandPalette.textPrimary)
            .lineLimit(1).minimumScaleFactor(0.8)
            .padding(.horizontal, 10)
            .frame(minHeight: NoopMetrics.sourceBadgeHeight)
            .background(GooseHue.closest(to: tint).chipFill(on: surface), in: Capsule())
    }
    #else
    public var body: some View {
        // `.frame(height:)` centres its content by default, so the label sits mid-capsule for free. Noted
        // because the Android twin pinned the same 18 with `heightIn` applied to the label itself, which
        // top-aligns — same number, different render. That one is matched to this, not the reverse.
        Text(text).labelCase().font(.system(size: 10, weight: .semibold, design: .rounded)).tracking(0.5)
            .padding(.horizontal, 9).frame(height: NoopMetrics.sourceBadgeHeight)
            .background(tint.opacity(0.16), in: Capsule(style: .continuous))
            .foregroundStyle(tint)
            .overlay(Capsule(style: .continuous).strokeBorder(tint.opacity(0.34), lineWidth: 1))
    }
    #endif
}

// MARK: - Numeric field helpers (iOS soft-keyboard)

public extension View {
    /// Configures a TextField for whole-number-or-decimal entry on iOS: the decimal-pad
    /// keyboard (handles both integer Avg-HR and decimal calories). No-op on macOS
    /// (hardware keyboard), so the SAME shared view compiles on both. Pair with
    /// `.keyboardDoneToolbar(...)` on the enclosing view to add a Done button (the decimal
    /// pad has no return key).
    func numericKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.decimalPad).textContentType(nil)
        #else
        self
        #endif
    }

    /// Adds a single trailing "Done" button to the software-keyboard accessory bar that
    /// resigns the given focus binding. iOS-only; the keyboard toolbar is hosted by the
    /// keyboard itself, so it works inside a sheet with no NavigationStack. No-op on macOS.
    func keyboardDoneToolbar<Value: Hashable>(_ focus: FocusState<Value?>.Binding) -> some View {
        #if os(iOS)
        self.toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus.wrappedValue = nil }
                    .font(StrandFont.body)
                    .foregroundStyle(StrandPalette.accent)
            }
        }
        #else
        self
        #endif
    }
}

// MARK: - Buttons (Titanium & Gold) — ADDED additively, no existing API touched.
//
// Three house button styles for primary actions, secondary chrome and ghost/gold
// CTAs. Drop in via `.buttonStyle(.noopPrimary)` etc. on any `Button`. All read off
// the new gold tokens so they match Apple ⇄ Android. Pressed = subtle dim + scale.

/// Primary call-to-action: gold-gradient fill, dark gold-deep ink (700), rounded 13.
public struct NoopPrimaryButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        #if os(iOS)
        NoopButtonFace(configuration: configuration, kind: .primary, fullWidth: true)
        #else
        let pressed = configuration.isPressed
        return configuration.label
            .font(StrandFont.body.weight(.bold))
            .foregroundStyle(StrandPalette.goldDeepText)
            .padding(.vertical, 11).padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(LinearGradient(gradient: StrandPalette.goldGradient, startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            // A crisp, subtle NEUTRAL elevation — the gold cast-glow read as too much against the
            // clean design, so it's a soft dark lift now, no bloom.
            .shadow(color: .black.opacity(pressed ? 0.08 : 0.16), radius: 6, x: 0, y: 3)
            .opacity(pressed ? 0.9 : 1)
            .scaleEffect(pressed ? 0.98 : 1)
            .animation(StrandMotion.interactive, value: pressed)
            .contentShape(Rectangle())
        #endif
    }
}

/// Secondary: inset well + 1px white-12 border + primary text. Quieter than gold.
public struct NoopSecondaryButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        #if os(iOS)
        NoopButtonFace(configuration: configuration, kind: .secondary, fullWidth: true)
        #else
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return configuration.label
            .font(StrandFont.body.weight(.semibold))
            .foregroundStyle(StrandPalette.textPrimary)
            .padding(.vertical, 11).padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(shape.fill(StrandPalette.surfaceInset))
            .overlay(shape.strokeBorder(StrandPalette.hairline, lineWidth: 1))
            .opacity(pressed ? 0.82 : 1)
            .scaleEffect(pressed ? 0.98 : 1)
            .animation(StrandMotion.interactive, value: pressed)
            .contentShape(Rectangle())
        #endif
    }
}

/// Ghost / gold: transparent + 1px gold@.3 hairline + gold text. Tertiary CTA.
public struct NoopGhostButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        #if os(iOS)
        NoopButtonFace(configuration: configuration, kind: .tertiary, fullWidth: true)
        #else
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return configuration.label
            .font(StrandFont.body.weight(.semibold))
            .foregroundStyle(StrandPalette.gold)
            .padding(.vertical, 11).padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .background(shape.fill(StrandPalette.gold.opacity(pressed ? 0.10 : 0)))
            .overlay(shape.strokeBorder(StrandPalette.gold.opacity(0.3), lineWidth: 1))
            .scaleEffect(pressed ? 0.98 : 1)
            .animation(StrandMotion.interactive, value: pressed)
            .contentShape(Rectangle())
        #endif
    }
}

public extension ButtonStyle where Self == NoopPrimaryButtonStyle {
    /// Gold-gradient primary CTA.
    static var noopPrimary: NoopPrimaryButtonStyle { .init() }
}
public extension ButtonStyle where Self == NoopSecondaryButtonStyle {
    /// Inset secondary button.
    static var noopSecondary: NoopSecondaryButtonStyle { .init() }
}
public extension ButtonStyle where Self == NoopGhostButtonStyle {
    /// Transparent gold-outline ghost button.
    static var noopGhost: NoopGhostButtonStyle { .init() }
}

// MARK: - Score state pill (SOLID / BUILDING / CALIBRATING / LIVE)
//
// ADDED additively — the existing `StatePill` (tone-based, in StatePill.swift) is
// untouched. This is the score-lifecycle chip the new design calls for: SOLID = gold
// fill, BUILDING = blue, CALIBRATING = slate, LIVE = gold dot with a pulsing halo.

public enum ScoreState: Sendable, Equatable {
    case solid        // a settled, trustworthy score
    case building     // accruing nights, not yet settled
    case calibrating  // baseline still forming
    case live         // streaming right now

    /// The chip's hue, drawn from the re-pointed palette (gold / blue / slate).
    public var color: Color {
        switch self {
        case .solid:        return StrandPalette.statusPositive // settled / trustworthy — WHOOP green
        case .live:         return StrandPalette.accent          // streaming now — WHOOP blue
        case .building:     return StrandPalette.sleepLight   // #4A90E2 blue
        case .calibrating:  return StrandPalette.textTertiary // #8A94A4 slate
        }
    }
    public var label: LocalizedStringKey {
        switch self {
        case .solid:       return "Solid"
        case .building:    return "Building"
        case .calibrating: return "Calibrating"
        case .live:        return "Live"
        }
    }
    var pulsing: Bool { self == .live }
}

/// The score-lifecycle chip: dot + hue@.12 fill + hue@.32 border + hue text. LIVE
/// pulses its dot. `text` overrides the default state label (e.g. "Building — 2 of 4").
public struct ScoreStatePill: View {
    public var state: ScoreState
    public var text: LocalizedStringKey?
    public init(_ state: ScoreState, text: LocalizedStringKey? = nil) {
        self.state = state; self.text = text
    }
    public var body: some View {
        #if os(iOS)
        HStack(spacing: 6) {
            Circle().fill(state.color).frame(width: 8, height: 8)
            Text(text ?? state.label).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(GooseHue.closest(to: state.color).chipFill(on: surface), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text ?? state.label)
        #else
        let hue = state.color
        return HStack(spacing: 6) {
            PulseDot(color: hue, pulsing: state.pulsing, size: 7)
            Text(text ?? state.label)
                .font(StrandFont.overline)
                .tracking(0.4)
                .foregroundStyle(hue)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule(style: .continuous).fill(hue.opacity(0.12)))
        .overlay(Capsule(style: .continuous).stroke(hue.opacity(0.32), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text ?? state.label)
        #endif
    }
    #if os(iOS)
    @Environment(\.gooseSurfaceHue) private var surface
    #endif
}

#if !os(iOS)
/// A small dot with an optional breathing pulse halo (LIVE). Honours Reduce Motion.
/// Local to the score pill so it doesn't disturb StatePill.swift's ConnectionDot.
private struct PulseDot: View {
    var color: Color
    var pulsing: Bool
    var size: CGFloat
    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Low Power Mode / "Reduce motion in NOOP". This halo is a `repeatForever` loop that never
    /// settles and is on screen for long stretches — a connected strap in Settings, a backfill on
    /// every scaffolded screen — so it belongs behind the same gate as the liquid surfaces.
    @ObservedObject private var motion = NoopMotionState.shared
    private var poseStill: Bool { motion.poseStill(reduceMotion) }
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ZStack {
            // Dark-mode only (#review): AdditiveBloom used to hide this expanding ring on light
            // (content.opacity(0)); now that we drop the offscreen bloom, gate it explicitly so light
            // mode stays ring-free (the resting dot + its shadow carry the live state there).
            if pulsing && scheme == .dark {
                Circle().fill(color)
                    .frame(width: size, height: size)
                    .scaleEffect(animate ? 2.4 : 1.0)
                    .opacity(animate ? 0.0 : 0.5)
                    // No .additiveBloom(): the .plusLighter blend forced an offscreen pass every
                    // frame of the repeatForever pulse, a continuous cost while a strap is backfilling
                    // (exactly when this live dot is on screen). The expanding/fading ring reads the
                    // same without it; the resting dot's shadow still carries the "live" glow.
            }
            Circle().fill(color)
                .frame(width: size, height: size)
                .shadow(color: color.opacity(0.8), radius: pulsing ? 4 : 2)
        }
        .frame(width: size, height: size)
        .onAppear { if pulsing && !poseStill { animate = true } }
        .animation(pulsing && !poseStill ? StrandMotion.breathe : nil, value: animate)
        .accessibilityHidden(true)
    }
}
#endif
