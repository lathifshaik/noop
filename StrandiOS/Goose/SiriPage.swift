import SwiftUI
import StrandDesign

// MARK: - Siri and Shortcuts
//
// The phrases registered in `NOOPShortcuts`, drawn as a chat: what to say, and what happens next.

struct SiriPage: View {
    @AppStorage(GooseCharacter.storageKey) private var characterRaw = GooseCharacter.goose.rawValue
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var shortcutsMissing = false

    /// Siri matches the name under the app's icon, so the phrases print that name.
    private static let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Goose"

    var body: some View {
        ScreenScaffold(title: "Siri and Shortcuts") {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                hero
                GooseSectionTitle("Say this")
                SiriExchange(phrase: "\u{201C}Sync my \(Self.appName) strap\u{201D}", reply: "Syncing your strap.",
                             symbol: "icloud", hue: .charge)
                SiriExchange(phrase: "\u{201C}Buzz my \(Self.appName) strap\u{201D}", reply: "Goose opens and your wrist buzzes.",
                             symbol: "applewatch.radiowaves.left.and.right", hue: .effort)
                SiriExchange(phrase: "\u{201C}Mark a moment in \(Self.appName)\u{201D}", reply: "Moment marked.",
                             symbol: "mappin.and.ellipse", hue: .rest)
                GooseSectionTitle("Build your own")
                recipe
            }
        }
    }

    private var hero: some View {
        let character = GooseCharacter.resolve(characterRaw)
        return VStack(alignment: .leading, spacing: 0) {
            CharacterScene(character: character, pose: .named(.ready, for: character), mood: .ready,
                           height: 172, characterWidth: 184)
            VStack(alignment: .leading, spacing: 2) {
                Text("Just ask").font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Sync your strap, buzz it or mark a moment from Siri, Spotlight, the Shortcuts app, or a Back Tap or automation. No setup needed.")
                    .font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, GooseStyle.blockPadding)
            .padding(.top, 14)
            .padding(.bottom, GooseStyle.blockPadding)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(StrandPalette.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }

    private var recipe: some View {
        let steps = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: NoopMetrics.space3))
                                                 : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        return VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            steps {
                step("iphone", "Double-tap your iPhone")
                arrow
                step("link", "Your Shortcut")
                arrow
                step("applewatch.radiowaves.left.and.right", "Strap buzzes")
            }
            .accessibilityElement(children: .combine)
            Text("Wire these actions into a Back Tap, a Focus automation, or a longer Shortcut. For example, double-tap the back of your iPhone to buzz the strap.")
                .font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                guard let url = URL(string: "shortcuts://") else { return }
                openURL(url) { opened in shortcutsMissing = !opened }
            } label: {
                Text("Open Shortcuts").frame(maxWidth: .infinity)
            }
            .buttonStyle(GooseButtonStyle())
            if shortcutsMissing {
                Text("The Shortcuts app didn't open. It may have been removed from this iPhone. You can get it again from the App Store.")
                    .font(GooseStyle.caption).foregroundStyle(StrandPalette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .gooseBlock(.warm, radius: GooseStyle.heroRadius)
    }

    private func step(_ symbol: String, _ title: LocalizedStringKey) -> some View {
        VStack(spacing: NoopMetrics.space2) {
            GooseSpot(symbol, hue: .warm, size: 64)
            Text(title).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var arrow: some View {
        Image(systemName: textSize.isAccessibilitySize ? "chevron.down" : "chevron.right")
            .font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            .frame(minHeight: textSize.isAccessibilitySize ? 0 : 64)
            .accessibilityHidden(true)
    }
}

private struct SiriExchange: View {
    let phrase: LocalizedStringKey
    let reply: LocalizedStringKey
    let symbol: String
    let hue: GooseHue

    var body: some View {
        VStack(spacing: 6) {
            Text(phrase).font(GooseStyle.number).foregroundStyle(Color.white)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, GooseStyle.blockPadding).padding(.vertical, 14)
                .background(hue.solid, in: bubble(trailing: 8))
                .padding(.leading, NoopMetrics.space10)
                .frame(maxWidth: .infinity, alignment: .trailing)
            HStack(spacing: 10) {
                Image(systemName: symbol).font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(hue.strong)
                    .frame(width: 36, height: 36)
                    .background(GooseStyle.trackOnHue, in: Circle())
                    .accessibilityHidden(true)
                Text(reply).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 10).padding(.trailing, NoopMetrics.space4).padding(.vertical, 10)
            .background(hue.pale, in: bubble(leading: 8))
            .padding(.trailing, NoopMetrics.space10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    /// Round everywhere but the corner the bubble is spoken from.
    private func bubble(leading: CGFloat = GooseStyle.blockRadius,
                        trailing: CGFloat = GooseStyle.blockRadius) -> UnevenRoundedRectangle {
        let r = GooseStyle.blockRadius
        return UnevenRoundedRectangle(topLeadingRadius: r, bottomLeadingRadius: leading,
                                      bottomTrailingRadius: trailing, topTrailingRadius: r, style: .continuous)
    }
}
