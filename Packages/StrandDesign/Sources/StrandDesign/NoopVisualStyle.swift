import SwiftUI

// MARK: - NOOP visual foundation
//
// These tokens describe the visual treatment used by NOOP's existing views. They deliberately
// contain no navigation, state, or domain semantics: screens keep their current hierarchy and data
// bindings, while cards, gauges, typography, and chrome share one maintainable source of truth.

public enum NoopVisualStyle {
    // Neutral, low-chroma surfaces sampled from the supplied dark-mode reference.
    public static let canvas = Color(light: "#F3F4F6", dark: "#1D1E23")
    public static let surface = Color(light: "#FFFFFF", dark: "#2A2C34")
    public static let surfaceTop = Color(light: "#FFFFFF", dark: "#30323B")
    public static let surfaceBottom = Color(light: "#F4F5F7", dark: "#282A31")
    public static let inset = Color(light: "#E8E9ED", dark: "#23252C")

    public static let border = Color(light: "#D8DAE0", dark: "#373A44")
    public static let borderHighlight = Color(light: "#FFFFFF", dark: "#4B4E59")
    public static let divider = Color(light: "#E4E5E9", dark: "#383A43")

    public static let primaryText = Color(light: "#17181C", dark: "#F7F7FA")
    public static let secondaryText = Color(light: "#555861", dark: "#C3C4CA")
    public static let tertiaryText = Color(light: "#7D808A", dark: "#7D7F88")

    public static let brand = Color(light: "#2F6FDE", dark: "#7DB2FF")
    public static let brandDeep = Color(light: "#1F55B5", dark: "#4C8DF0")
    public static let brandGlow = Color(light: "#5B95F0", dark: "#9CC6FF")

    #if os(iOS)
    public static let cardRadius: CGFloat = GooseStyle.blockRadius
    #else
    public static let cardRadius: CGFloat = GooseStyle.cardRadius
    #endif
    public static let compactCardRadius: CGFloat = GooseStyle.tileRadius
    public static let compactRadius: CGFloat = 16
    public static let pillRadius: CGFloat = 999
    public static let pagePadding: CGFloat = 16
    public static let cardPadding: CGFloat = 16
    public static let itemGap: CGFloat = 12
    public static let sectionGap: CGFloat = 26
}

// MARK: - Tint to block colour

public extension GooseHue {
    /// The block colour closest to a tint, so callers that name a metric's colour get its coloured block.
    /// Greys, near-clear tints and nil stay `.plain`.
    static func closest(to tint: Color?) -> GooseHue {
        guard let tint else { return .plain }
        let c = ColorComponentCache.components(of: tint)
        let high = max(c.r, c.g, c.b), low = min(c.r, c.g, c.b), chroma = high - low
        guard c.a > 0.02, chroma > 0.15 else { return .plain }
        var angle = high == c.r ? (c.g - c.b) / chroma : high == c.g ? 2 + (c.b - c.r) / chroma : 4 + (c.r - c.g) / chroma
        angle *= 60
        if angle < 0 { angle += 360 }
        switch angle {
        case 12..<26:
            // The palette's rose sits a hair from Effort's orange, but it means heart or alert.
            let rose = ColorComponentCache.components(of: StrandPalette.metricRose)
            let same = abs(rose.r - c.r) + abs(rose.g - c.g) + abs(rose.b - c.b) < 0.03
            return same ? .heart : .effort
        case 26..<75:   return .warm
        case 75..<205:  return .oxygen
        case 205..<232: return .charge
        case 232..<253: return .rest
        case 253..<300: return .breath
        default:        return .heart
        }
    }
}

private struct GooseSurfaceHueKey: EnvironmentKey {
    static let defaultValue: GooseHue? = nil
}

extension EnvironmentValues {
    /// The colour of the card a control sits on, nil on the page itself. White controls turn grey on a
    /// white card, where they would otherwise disappear.
    var gooseSurfaceHue: GooseHue? {
        get { self[GooseSurfaceHueKey.self] }
        set { self[GooseSurfaceHueKey.self] = newValue }
    }
}

extension GooseHue {
    /// A chip's fill: its own pale colour on white or on the page, white on a coloured block.
    func chipFill(on surface: GooseHue?) -> Color {
        if let surface, surface != .plain { return StrandPalette.surfaceRaised }
        return self == .plain ? Self.controlFill(on: surface) : pale
    }

    /// The quiet fill for a control on a card of the given colour.
    static func controlFill(on surface: GooseHue?) -> Color {
        surface == .plain ? GooseStyle.track : StrandPalette.surfaceRaised
    }
}

/// Shared card/panel treatment: one solid colour on iOS, gradient and soft elevation elsewhere.
/// On iOS `tint` picks the coloured block; elsewhere it stays a faint wash.
public struct NoopPanelSurface: View {
    public var tint: Color?
    public var cornerRadius: CGFloat
    public var elevated: Bool
    public var surfaceOpacity: Double
    #if !os(iOS)
    @Environment(\.colorScheme) private var scheme
    #endif

    public init(
        tint: Color? = nil,
        cornerRadius: CGFloat = NoopVisualStyle.cardRadius,
        elevated: Bool = false,
        surfaceOpacity: Double = 1
    ) {
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.elevated = elevated
        self.surfaceOpacity = surfaceOpacity
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        #if os(iOS)
        // One flat fill, no rim, gradient or shadow: the cheapest thing to composite in a long scroll.
        shape.fill(GooseHue.closest(to: tint).pale).opacity(surfaceOpacity)
        #else
        shape
            .fill(
                LinearGradient(
                    colors: [NoopVisualStyle.surfaceTop, NoopVisualStyle.surfaceBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay {
                if let tint {
                    shape.fill(
                        LinearGradient(
                            colors: [tint.opacity(0.055), tint.opacity(0.012), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
            }
            .overlay(
                shape.strokeBorder(
                    LinearGradient(
                        colors: [NoopVisualStyle.borderHighlight.opacity(0.72), NoopVisualStyle.border.opacity(0.52)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.8
                )
            )
            .shadow(
                color: scheme == .dark ? .black.opacity(elevated ? 0.34 : 0.18) : .black.opacity(0.10),
                radius: elevated ? 18 : 9,
                x: 0,
                y: elevated ? 10 : 5
            )
            .opacity(surfaceOpacity)
        #endif
    }
}

/// Shared edge-to-edge chrome for sheet and split-view headers. Unlike a card it has no
/// rounded outline or elevation, but it uses the same top-lit surface ramp and divider token.
public struct NoopChromeSurface: View {
    public init() {}

    public var body: some View {
        #if os(iOS)
        NoopVisualStyle.canvas
        #else
        LinearGradient(
            colors: [NoopVisualStyle.surfaceTop, NoopVisualStyle.surfaceBottom],
            startPoint: .top,
            endPoint: .bottom
        )
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(NoopVisualStyle.divider)
                .frame(height: 0.5)
        }
        #endif
    }
}

public extension View {
    func noopPanel(
        tint: Color? = nil,
        cornerRadius: CGFloat = NoopVisualStyle.cardRadius,
        elevated: Bool = false,
        surfaceOpacity: Double = 1
    ) -> some View {
        background {
            NoopPanelSurface(
                tint: tint,
                cornerRadius: cornerRadius,
                elevated: elevated,
                surfaceOpacity: surfaceOpacity
            )
        }
    }
}
