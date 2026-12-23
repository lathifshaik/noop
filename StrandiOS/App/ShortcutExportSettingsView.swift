#if os(iOS)
import SwiftUI
import StrandDesign

/// #155 — the opt-in surface for the Apple-Health-free export. Sideloaded installs (free 7-day
/// signing) can't carry the HealthKit entitlement, so HealthKitBridge never runs for them; this
/// toggle instead has NOOP rewrite Documents/noop_sync.txt on every background transition, and the
/// user's Siri Shortcut reads the file and logs the rows into Apple Health. Default OFF.
struct ShortcutExportSettingsView: View {
    @AppStorage(ShortcutHealthExport.enabledKey) private var enabled = false
    @AppStorage(GooseCharacter.storageKey) private var characterRaw = GooseCharacter.goose.rawValue

    var body: some View {
        DataPage(title: "Shortcuts export") {
            hero
            GooseSectionTitle("How it travels")
            ShortcutExportJourney()
            GooseSectionTitle("What is in the file", note: settingsText("Every 15 minutes"))
            file
            VStack(alignment: .leading, spacing: NoopMetrics.space1) {
                Text("Set up the Shortcut").font(GooseStyle.cardTitle).accessibilityAddTraits(.isHeader)
                Text("The setup guide and the pre-built Shortcut live in the project wiki on GitHub.")
                    .font(GooseStyle.bodyStrong)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .dataSolid(.rest)
            SettingsNote(settingsText("Read straight from your strap. Off by default. No HealthKit entitlement needed."))
        }
    }

    private var hero: some View {
        let character = GooseCharacter.resolve(characterRaw)
        return VStack(spacing: 0) {
            CharacterScene(character: character, pose: .named(.steady, for: character), mood: .steady,
                           height: 176, characterWidth: 190)
            Toggle(isOn: $enabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Export for Shortcuts").font(GooseStyle.sectionTitle)
                        .foregroundStyle(StrandPalette.textPrimary)
                    Text("Strap data into Apple Health without HealthKit. For sideloaded installs.")
                        .font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .toggleStyle(.switch).tint(GooseHue.charge.strong)
            .padding(.horizontal, GooseStyle.blockPadding)
            .padding(.vertical, NoopMetrics.space4)
        }
        .background(StrandPalette.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }

    /// Made-up figures in the file's real layout, drawn from the same writer the export uses.
    private static let example: [ShortcutHealthExport.Window] = {
        let morning = Calendar.current.date(bySettingHour: 8, minute: 15, second: 0, of: Date()) ?? Date()
        let start = Int(morning.timeIntervalSince1970)
        return [.init(start: start, hr: 62, hrvMs: 58.4, steps: 112),
                .init(start: start + 900, hr: 71, hrvMs: 51, steps: 640),
                .init(start: start + 1800, hr: 96, hrvMs: 33.2, steps: 1480)]
    }()

    private var file: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space4) {
            Text("An example, not your data").font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
            DataTable(heads: [settingsText("Heart"), settingsText("HRV"), settingsText("Steps")],
                      lines: Self.example.map { window in
                .init(name: AppClock.hourMinute(unix: window.start),
                      cells: ["\(window.hr ?? 0)", String(format: "%.1f", window.hrvMs ?? 0), "\(window.steps ?? 0)"])
            })
            VStack(alignment: .leading, spacing: 2) {
                Text("One line looks like this").font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                Text(verbatim: ShortcutHealthExport.line(Self.example[0], timeZone: .current))
                    .font(.system(.footnote, design: .monospaced, weight: .semibold))
                    .foregroundStyle(StrandPalette.textPrimary)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 14).padding(.vertical, NoopMetrics.space3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GooseStyle.track, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            DataHead(symbol: "folder", hue: .warm, title: ShortcutHealthExport.fileName,
                     note: settingsText("In Files: On My iPhone, Goose"))
        }
        .gooseBlock()
    }
}

/// Strap, file, Shortcut, Apple Health: each step a stair further in.
private struct ShortcutExportJourney: View {
    @Environment(\.dynamicTypeSize) private var textSize

    private struct Step: Identifiable {
        let id: Int
        let symbol: String, hue: GooseHue, title: LocalizedStringKey, note: LocalizedStringKey
    }

    private let steps = [
        Step(id: 0, symbol: "applewatch", hue: .charge, title: "Your strap", note: "Heart rate, HRV and steps"),
        Step(id: 1, symbol: "doc.text", hue: .warm, title: "A plain text file", note: "Rewritten each time you leave the app"),
        Step(id: 2, symbol: "wand.and.stars", hue: .rest, title: "Your Siri Shortcut", note: "Reads the file"),
        Step(id: 3, symbol: "heart", hue: .heart, title: "Apple Health", note: "Everything is logged")]

    var body: some View {
        let stair: CGFloat = textSize.isAccessibilitySize ? 0 : 34
        VStack(alignment: .leading, spacing: 0) {
            ForEach(steps) { step in
                HStack(spacing: NoopMetrics.space3) {
                    GooseSpot(step.symbol, hue: step.hue, size: 44)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(step.title).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                        Text(step.note).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .gooseBlock(step.hue, radius: GooseStyle.readingRadius, padding: 14)
                .accessibilityElement(children: .combine)
                .padding(.leading, CGFloat(step.id) * stair)
                .padding(.trailing, CGFloat(3 - step.id) * stair)
                if step.id < 3 {
                    Rectangle().fill(step.hue.mid).frame(width: 14, height: 18)
                        .padding(.leading, CGFloat(step.id) * stair + 118)
                        .accessibilityHidden(true)
                }
            }
        }
    }
}
#endif
