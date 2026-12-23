import SwiftUI
import StrandDesign
import StrandAnalytics

// MARK: - The HRV reading page. `HRVSnapshotView` captures, checks and saves; these only show it.

/// Sixty ticks, one per second of the capture, around the character and the figure.
struct HrvRing: View {
    let value: String
    /// Seconds captured so far, out of `seconds`.
    let done: Int
    let seconds: Int
    let spoken: String

    var body: some View {
        ZStack {
            Canvas { ctx, size in
                let middle = CGPoint(x: size.width / 2, y: size.height / 2), r = min(size.width, size.height) / 2
                for i in 0..<seconds {
                    var tick = ctx
                    tick.translateBy(x: middle.x, y: middle.y)
                    tick.rotate(by: .degrees(Double(i) / Double(seconds) * 360))
                    tick.fill(Path(roundedRect: CGRect(x: -5, y: -r, width: 10, height: 34), cornerRadius: 5),
                              with: .color(i < done ? GooseHue.rest.strong : GooseStyle.trackOnHue))
                }
            }
            VStack(spacing: 0) {
                BreatheGoose(mood: .steady, width: 104)
                Text(verbatim: value).font(.system(size: 76, weight: .heavy)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .frame(height: 78)
                Text("ms RMSSD").font(.system(size: 16, weight: .bold))
            }
            .foregroundStyle(StrandPalette.textPrimary)
            .frame(width: 190)
        }
        .frame(height: 318)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }
}

/// Time left and beats gathered, while a capture runs.
struct HrvCounts: View {
    let left: Int
    let beats: Int

    var body: some View {
        HStack(spacing: NoopMetrics.space8) {
            VStack(spacing: 0) {
                GooseNumber("\(left)", unit: "s", font: GooseStyle.blockNumber)
                Text("left").font(GooseStyle.name)
            }
            VStack(spacing: 0) {
                GooseNumber("\(beats)", font: GooseStyle.blockNumber)
                Text("beats").font(GooseStyle.name)
            }
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .frame(maxWidth: .infinity)
        // The ring already speaks both.
        .accessibilityHidden(true)
    }
}

/// The finished reading.
struct HrvResultCard: View {
    let result: HRVAnalyzer.HRVResult
    let saved: Bool
    let canRetake: Bool
    let save: () -> Void
    let again: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Your reading").font(GooseStyle.name).accessibilityAddTraits(.isHeader)
                Spacer(minLength: NoopMetrics.space2)
                BreatheTag(String(localized: "Reading complete"))
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(verbatim: HRVSnapshotView.format(result.rmssd, "%.0f"))
                    .font(.system(size: 84, weight: .heavy)).monospacedDigit()
                Text("ms RMSSD").font(GooseStyle.headline)
            }
            .lineLimit(1).minimumScaleFactor(0.4)
            .accessibilityElement(children: .combine)
            BreatheRow(spacing: NoopMetrics.space2) {
                GooseFact("SDNN", value: result.sdnn.map { String(format: "%.0f", $0) }, unit: "ms")
                GooseFact("Mean HR", value: HRVSnapshotView.meanHR(meanNN: result.meanNN).map { String(format: "%.0f", $0) },
                          unit: "bpm")
                GooseFact("Beats", value: "\(result.nClean)", unit: String(localized: "used"))
            }
            Text("Done. Save this reading to keep it in your trends.").font(GooseStyle.name)
                .fixedSize(horizontal: false, vertical: true)
            BreatheRow {
                Button(saved ? "Saved" : "Save", action: save)
                    .buttonStyle(BreatheWideStyle()).disabled(saved)
                Button("Take another reading", action: again)
                    .buttonStyle(BreatheWideStyle(kind: .light)).disabled(!canRetake)
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(GooseHue.rest.solid, in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
        // White on solid colour reads the same in light and dark.
        .environment(\.colorScheme, .light)
    }
}

/// How the reading is made, a figure to a row, then its limits.
struct HrvMethod: View {
    let caveat: String

    var body: some View {
        GooseSectionTitle("How this is measured")
        row(HRVSnapshotView.captureSeconds, "seconds of your beat-to-beat (R-R) intervals from the strap")
        row(HRVAnalyzer.minBeats, "clean beats at least, after range and ectopic-beat filtering")
        row(1, "method, RMSSD, computed the same way as your overnight HRV")
        Text(verbatim: caveat).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .gooseBlock(.warm)
    }

    private func row(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: NoopMetrics.space4) {
            Text(verbatim: "\(number)").font(GooseStyle.blockNumber).foregroundStyle(StrandPalette.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(width: 66)
            Text(text).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .gooseBlock()
        .accessibilityElement(children: .combine)
    }
}
