import SwiftUI
import StrandDesign
import StrandAnalytics

// MARK: - Goose Day page: recovery, strain and sleep as three tanks, then the week

struct CoupledHero: View {
    /// Push, Maintain or Rest. Nil until there is enough to say one.
    let word: String?
    let mood: CharacterMood
    let recovery: Double?
    let strain: Double?
    let sleep: Double?
    let best: ClosedRange<Int>?
    let bestText: String
    /// Says whose number this is when it is not this morning's.
    let state: String?
    @AppStorage(GooseCharacter.storageKey) private var characterRaw = GooseCharacter.goose.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    if let word {
                        Text("Your body says").font(GooseStyle.name)
                        Text(word).font(GooseStyle.heroNumber).lineLimit(1).minimumScaleFactor(0.5)
                    } else {
                        Text("Not enough nights to say yet").font(GooseStyle.headline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let state {
                        Text(state).font(GooseStyle.label).foregroundStyle(GooseStyle.onSceneSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                let size = GooseTopper.size(136)
                CharacterView(.resolve(characterRaw), mood: mood)
                    .frame(width: size.width, height: size.height).accessibilityHidden(true)
            }
            HStack(alignment: .top, spacing: 14) {
                CoupledTank(name: "Recovery", value: recovery.map { "\(Int($0.rounded()))%" },
                            share: recovery.map { $0 / 100 }, hue: .charge)
                CoupledTank(name: "Strain", value: strain.map { String(format: "%.1f", $0) }, unit: String(localized: "of 21"),
                            share: strain.map { $0 / 21 }, hue: .effort, best: best, bestText: bestText)
                CoupledTank(name: "Sleep", value: sleep.map { "\(Int($0.rounded()))%" },
                            share: sleep.map { $0 / 100 }, hue: .rest)
            }
        }
        .foregroundStyle(GooseStyle.onScene)
        .padding(GooseStyle.blockPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GooseStyle.scene(mood).sky, in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
        // The scene keeps its colours in dark mode, so what stands on it does too.
        .environment(\.colorScheme, .light)
    }
}

private struct CoupledTank: View {
    let name: LocalizedStringKey
    let value: String?
    var unit: String?
    let share: Double?
    let hue: GooseHue
    var best: ClosedRange<Int>?
    var bestText = ""

    private static let height: CGFloat = 232

    var body: some View {
        let fill = Self.height * min(1, max(0, share ?? 0)), onFill = fill >= 62
        VStack(spacing: NoopMetrics.space2) {
            ZStack(alignment: .bottom) {
                Color.white
                RoundedRectangle(cornerRadius: min(28, fill / 2), style: .continuous).fill(hue.solid).frame(height: fill)
                if let best {
                    VStack(spacing: 0) {
                        Text("Best today").font(GooseStyle.noteStrong)
                        Text(bestText).font(GooseStyle.unit)
                        Spacer(minLength: 0)
                    }
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.top, 5).padding(.horizontal, 4)
                    .frame(maxWidth: .infinity)
                    .frame(height: Self.height * CGFloat(best.upperBound - best.lowerBound) / 21)
                    .background(hue.mid, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal, 7)
                    .offset(y: -Self.height * CGFloat(best.lowerBound) / 21)
                }
                VStack(spacing: 0) {
                    Text(value ?? "–").font(GooseStyle.tileNumber).monospacedDigit()
                    if let unit, value != nil { Text(unit).font(GooseStyle.noteStrong) }
                }
                .lineLimit(1).minimumScaleFactor(0.5)
                .foregroundStyle(onFill ? Color.white : GooseStyle.onScene)
                .padding(.horizontal, 6).padding(.bottom, unit == nil ? 18 : 8)
            }
            .frame(height: Self.height)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            Text(name).font(GooseStyle.name).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct CoupledNight: View {
    let asleep: Double?
    let need: Double
    let span: String?

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Last night").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                    if let asleep {
                        GooseNumber(GooseText.duration(asleep), unit: String(localized: "slept"))
                    } else {
                        InsightsText(String(localized: "No sleep tracked last night"), font: GooseStyle.body)
                    }
                }
                Spacer(minLength: NoopMetrics.space2)
                InsightsDisc(symbol: "chevron.right")
            }
            if let asleep {
                GooseCompareBar(asleep / max(1, need), color: GooseHue.rest.strong, track: GooseStyle.trackOnHue, height: 30)
            }
            if asleep != nil || span != nil {
                InsightsRow {
                    if let span { InsightsText(span) }
                    Spacer(minLength: 0)
                    if asleep != nil {
                        Text("\(GooseText.duration(need)) needed").font(GooseStyle.unit)
                            .foregroundStyle(StrandPalette.textPrimary)
                    }
                }
            }
        }
        .gooseBlock(.rest)
    }
}

/// Seven days of the three numbers. A day with nothing keeps its place, empty.
struct CoupledWeek: View {
    struct Day: Identifiable {
        let id: String
        let letter: String
        let name: String
        let recovery: Double?
        let strain: Double?
        let sleep: Double?
    }

    let days: [Day]

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            GooseSectionTitle("Your week, together")
            VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                row("Recovery", unit: "%", hue: .charge, days.map(\.recovery))
                row("Strain", unit: String(localized: "of 21"), hue: .effort, days.map(\.strain))
                row("Sleep", unit: "%", hue: .rest, days.map(\.sleep))
                HStack(spacing: 0) {
                    ForEach(days) { day in
                        Text(day.letter).font(.system(size: 13, weight: day.id == days.last?.id ? .heavy : .semibold))
                            .foregroundStyle(day.id == days.last?.id ? StrandPalette.textPrimary : StrandPalette.textSecondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
            }
            .gooseBlock()
            InsightsNote(String(localized: "Bigger circles are higher days for that row. Read down a column to see one day."))
        }
    }

    private func row(_ name: LocalizedStringKey, unit: String, hue: GooseHue, _ values: [Double?]) -> some View {
        let known = values.compactMap { $0 }, range = (known.min() ?? 0)...(known.max() ?? 1)
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(name).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                Spacer(minLength: 0)
                Text(unit).font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
            }
            .accessibilityHidden(true)
            HStack(spacing: 0) {
                ForEach(Array(values.enumerated()), id: \.offset) { i, value in
                    let last = i == values.count - 1
                    ZStack {
                        if let value {
                            // At the narrowest phone a column is 41 points, which the largest circle must fit.
                            let across = 28 + 13 * GooseGraph.fraction(value, in: range)
                            Circle().fill(last ? hue.solid : hue.mid).frame(width: across, height: across)
                            Text("\(Int(value.rounded()))").font(.system(size: 13, weight: .heavy)).monospacedDigit()
                                .foregroundStyle(last ? Color.white : StrandPalette.textPrimary)
                        } else {
                            Circle().fill(GooseStyle.track).frame(width: 10, height: 10)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(name))
            .accessibilityValue(zip(days, values).map { day, value in
                "\(day.name): " + (value.map { "\(Int($0.rounded()))" } ?? String(localized: "No data"))
            }.joined(separator: ", "))
        }
    }
}

/// While the baseline builds: how many nights are left, and why it restarted if it did.
struct CoupledCalibration: View {
    let countdown: String
    let unlock: String
    let progress: String
    let restarted: String?

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            HStack(alignment: .firstTextBaseline) {
                Text(countdown).font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                Spacer(minLength: NoopMetrics.space2)
                InsightsTag(IntelligenceWords.confidence(.calibrating), .white)
            }
            InsightsText(unlock, font: GooseStyle.body)
            InsightsText(progress)
            if let restarted { InsightsText(restarted.replacingOccurrences(of: " — ", with: ". ")) }
        }
        .gooseBlock(.charge)
        .accessibilityElement(children: .combine)
    }
}
