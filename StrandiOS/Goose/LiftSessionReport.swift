import SwiftUI
import StrandDesign

// MARK: - A finished lift session: the blocks that read it back

/// Volume on its solid block, with session load and the measured Effort beside each other below.
struct LiftSessionFigures: View {
    let volume: String?
    let volumeNote: String
    let load: String?
    let loadNote: String
    let effort: String?

    var body: some View {
        VStack(spacing: NoopMetrics.rowSpacing) {
            HStack(alignment: .bottom, spacing: NoopMetrics.space2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Volume").font(GooseStyle.name)
                    Text(volume ?? "–").font(GooseStyle.heroNumber).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(volumeNote).font(GooseStyle.caption).fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18)
            .background(GooseHue.effort.solid, in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
            .accessibilityElement(children: .combine)
            LiftButtonPair {
                GooseReadingTile("Session load", value: load, note: loadNote, hue: .warm)
                GooseReadingTile("Effort", value: effort, note: String(localized: "measured from heart rate"), hue: .heart)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// One set as it was lifted.
struct LiftPerformedSet: View {
    let mark: String
    let warmup: Bool
    let value: String
    let rpe: String?
    let rest: String?

    var body: some View {
        HStack(spacing: NoopMetrics.space2) {
            Text(mark).font(GooseStyle.rowNumber).monospacedDigit()
                .frame(minWidth: 40, minHeight: 44)
                .background(warmup ? GooseHue.warm.pale : Color.clear, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            HStack(spacing: NoopMetrics.space2) {
                Text(value).font(GooseStyle.rowNumber).monospacedDigit()
                    .lineLimit(2).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) {
                    if let rpe { Text(rpe).font(GooseStyle.unit) }
                    if let rest { Text(rest).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary) }
                }
            }
            .padding(.horizontal, NoopMetrics.space3)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(warmup ? StrandPalette.surfaceBase : GooseHue.effort.pale,
                        in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .accessibilityElement(children: .combine)
    }
}

/// A named figure at the foot of an exercise.
struct LiftSummaryCell: View {
    let title: LocalizedStringKey
    let value: String
    let note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
            Text(value).font(GooseStyle.rowNumber).monospacedDigit().foregroundStyle(StrandPalette.textPrimary)
                .lineLimit(2).minimumScaleFactor(0.7)
            if let note { LiftCaption(verbatim: note) }
        }
        .padding(NoopMetrics.space3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(StrandPalette.surfaceBase, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// The mean rating on ten rising bars, and how many sets were hard.
struct LiftFeltBlock: View {
    let mean: Double?
    let meanText: String?
    let hard: String
    let hardCount: Int
    let note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Mean RPE").font(GooseStyle.name)
                    GooseNumber(meanText)
                }
                Spacer(minLength: NoopMetrics.space3)
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(1...10, id: \.self) { step in
                        let height = 14 + CGFloat(step) * 4
                        let part = min(1, max(0, (mean ?? 0) - Double(step - 1)))
                        GooseStyle.trackOnHue.frame(width: 12, height: height)
                            .overlay(alignment: .bottom) { GooseHue.effort.strong.frame(height: height * part) }
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                }
                .accessibilityHidden(true)
            }
            HStack {
                Text(hard).font(GooseStyle.name)
                Spacer(minLength: NoopMetrics.space2)
                Text("\(hardCount)").font(GooseStyle.factNumber).monospacedDigit()
            }
            .accessibilityElement(children: .combine)
            if let note { LiftCaption(verbatim: note) }
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .gooseBlock(.effort)
    }
}
