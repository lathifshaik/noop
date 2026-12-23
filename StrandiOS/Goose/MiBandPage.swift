import SwiftUI
import StrandDesign

/// What the band's export holds, in the range the owning screen has already picked and trimmed.
struct MiBandReadings {
    let steps, distance, energy, intensity: DataReading
    let restingHR, averageHR, peakHR, oxygen: DataReading
    let asleep, deep, rem, light, score: DataReading
    let stress, vitality: DataReading
}

/// The newest imported night that has its stages.
struct MiBandNight {
    let date: String
    let start: Int
    let end: Int
    let efficiency: Double?
    let runs: [GooseHills.Run]
    let rem, deep, light, awake: Double
}

struct MiBandCharts: View {
    let all: MiBandReadings
    let night: MiBandNight?
    let duration: (Double) -> String

    var body: some View {
        steps
        DataGrid(columns: 3) {
            MiBandFact(reading: all.distance)
            MiBandFact(reading: all.energy)
            MiBandFact(reading: all.intensity)
        }
        GooseSectionTitle("Heart and vitals")
        MiBandHeart(all: all)
        DataChartBlock(reading: all.oxygen)
        if let night {
            GooseSectionTitle("Last sleep", note: night.date)
            MiBandNightBlock(night: night, duration: duration)
        }
        GooseSectionTitle("Sleep")
        MiBandSleep(all: all)
        GooseSectionTitle("Wellbeing")
        DataPair {
            DataChartTile(reading: all.stress, leadsWithMean: true)
            DataChartTile(reading: all.vitality)
        }
        DataChartTile(reading: all.score)
    }

    private var steps: some View {
        let reading = all.steps, today = reading.asOf == settingsText("Today")
        return VStack(alignment: .leading, spacing: 0) {
            Text(today ? "Steps today" : "Steps").font(GooseStyle.name)
            DataValue(reading.latest.map(reading.format), font: GooseStyle.heroNumber)
            if reading.points.isEmpty {
                SettingsBody(settingsText("No readings recorded."))
            } else {
                if !today, let asOf = reading.asOf { Text(asOf).font(GooseStyle.label) }
                Text("Average \(reading.text(reading.mean))").font(GooseStyle.body)
                    .foregroundStyle(StrandPalette.textSecondary)
                if reading.points.count > 1 {
                    GoosePillars(reading.bars(limit: reading.points.count <= 31 ? 31 : 13, labels: true),
                                 hue: reading.hue, height: 210, range: reading.barRange,
                                 topperSize: GooseTopper.size(92), format: Self.short) { GooseTopper(mood: .train) }
                        .padding(.bottom, NoopMetrics.space3)
                    DataStats([("Lowest", reading.text(reading.lowest)), ("Highest", reading.text(reading.highest)),
                               ("Readings", "\(reading.points.count)")])
                }
                if reading.widened { SettingsBody(reading.note).padding(.top, NoopMetrics.space2) }
            }
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .gooseBlock(.effort, radius: GooseStyle.heroRadius)
    }

    /// Short enough to sit inside a bar.
    private static func short(_ value: Double) -> String {
        value < 1000 ? "\(Int(value.rounded()))"
            : (value / 1000).formatted(.number.precision(.fractionLength(1))) + "k"
    }
}

private struct MiBandFact: View {
    let reading: DataReading

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(reading.name).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
            DataValue(reading.latest.map(reading.format), font: GooseStyle.factNumber)
            if reading.points.count > 1 {
                GooseMiniBars(GooseGraph.thin(reading.values, to: 7), hue: .effort).padding(.vertical, 4)
                Text("Average \(reading.text(reading.mean))")
                Text("\(reading.text(reading.lowest)) to \(reading.text(reading.highest))")
            }
            Text(reading.points.isEmpty ? settingsText("No readings recorded.")
                 : reading.widened ? reading.note : reading.asOf ?? "")
        }
        .font(GooseStyle.note).foregroundStyle(StrandPalette.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .gooseBlock(radius: GooseStyle.factRadius, padding: 12)
        .accessibilityElement(children: .combine)
    }
}

/// Several readings of the same days, lined up and averaged into the same runs of days.
private struct MiBandDays {
    let labels: [String]
    let columns: [[Double?]]

    init(_ readings: [DataReading], limit: Int) {
        let days = Set(readings.flatMap { $0.points.map(\.day) }).sorted()
        let groups = days.count <= 31 ? days.count : limit
        columns = readings.map { reading in
            let byDay = Dictionary(reading.points.map { ($0.day, $0.value) }, uniquingKeysWith: { _, new in new })
            return GooseGraph.thin(days.map { byDay[$0] }, to: groups)
        }
        // Any reading's own bar labels would skip the days it lacks, so they are made from all the days.
        let all = DataReading(name: "", hue: .plain, points: days.map { .init(day: $0, value: 0) }, note: "", format: { _ in "" })
        labels = all.bars(limit: groups, labels: true).map(\.label)
    }
}

private struct MiBandHeart: View {
    let all: MiBandReadings

    var body: some View {
        let rows = [("Resting", all.restingHR), ("Average", all.averageHR), ("Peak", all.peakHR)]
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Resting heart rate").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                    DataValue(all.restingHR.latest.map(all.restingHR.format))
                }
                Spacer(minLength: NoopMetrics.space2)
                if let asOf = all.restingHR.asOf { DataTag(asOf) }
            }
            .accessibilityElement(children: .combine)
            if rows.allSatisfy({ $0.1.points.isEmpty }) {
                SettingsBody(settingsText("No readings recorded."))
            } else {
                MiBandHeartBars(days: MiBandDays([all.restingHR, all.averageHR, all.peakHR], limit: 13))
                SettingsBody(settingsText("Each bar runs from resting to peak. The dot is the average."))
                DataTable(heads: [settingsText("Now"), settingsText("Average"), settingsText("Lowest"), settingsText("Highest")],
                          lines: rows.map { name, reading in
                    .init(name: String(localized: String.LocalizationValue(name)),
                          cells: [reading.latest, reading.mean, reading.lowest, reading.highest]
                            .map { $0.map { "\(Int($0.rounded()))" } ?? "–" })
                })
                ForEach(rows.filter { $0.1.widened }, id: \.0) { SettingsBody($0.1.note) }
            }
        }
        .gooseBlock(.heart)
    }
}

private struct MiBandHeartBars: View {
    let days: MiBandDays

    var body: some View {
        Canvas { ctx, size in
            let resting = days.columns[0], average = days.columns[1], peak = days.columns[2]
            let known = days.columns.flatMap { $0 }.compactMap { $0 }
            guard let low = known.min(), let high = known.max() else { return }
            let range = low...max(high, low + 1), base = size.height - 26, count = CGFloat(max(1, days.labels.count))
            let step = size.width / count, bar = max(3, min(34, step * 0.7))
            func y(_ v: Double) -> CGFloat { 4 + (base - bar - 4) * (1 - GooseGraph.fraction(v, in: range)) }
            for i in days.labels.indices {
                let middle = (CGFloat(i) + 0.5) * step, last = i == days.labels.count - 1
                if let from = resting[i], let to = peak[i] {
                    let top = y(max(from, to)), rect = CGRect(x: middle - bar / 2, y: top, width: bar, height: y(min(from, to)) + bar - top)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: bar / 2),
                             with: .color(last ? GooseHue.heart.strong : GooseHue.heart.mid))
                    if bar >= 28 {
                        ctx.draw(Text(verbatim: "\(Int(to.rounded()))").font(.system(size: 13, weight: .heavy))
                            .foregroundColor(last ? GooseStyle.trackOnHue : StrandPalette.textPrimary),
                                 at: CGPoint(x: middle, y: top + 17))
                    }
                } else if let only = resting[i] ?? peak[i] {
                    ctx.fill(Path(ellipseIn: CGRect(x: middle - bar / 2, y: y(only), width: bar, height: bar)),
                             with: .color(GooseHue.heart.mid))
                }
                if let mean = average[i] {
                    let r = min(8, bar * 0.3)
                    ctx.fill(Path(ellipseIn: CGRect(x: middle - r, y: y(mean) + bar / 2 - r, width: r * 2, height: r * 2)),
                             with: .color(resting[i] != nil && peak[i] != nil ? GooseStyle.trackOnHue : GooseHue.heart.strong))
                }
                MiBandAxis.draw(days.labels[i], at: middle, strong: last, in: &ctx, size: size)
            }
        }
        .frame(height: 190)
        .accessibilityElement()
        .accessibilityLabel("Resting, average and peak heart rate each day. The table below gives the numbers.")
    }
}

private enum MiBandAxis {
    static func draw(_ label: String, at x: CGFloat, strong: Bool, in ctx: inout GraphicsContext, size: CGSize) {
        guard !label.isEmpty else { return }
        let words = ctx.resolve(Text(label).font(.system(size: 12, weight: strong ? .heavy : .semibold))
            .foregroundColor(strong ? StrandPalette.textPrimary : StrandPalette.textSecondary))
        let half = words.measure(in: size).width / 2
        ctx.draw(words, at: CGPoint(x: min(size.width - half, max(half, x)), y: size.height - 8))
    }
}

private struct MiBandNightBlock: View {
    let night: MiBandNight
    let duration: (Double) -> String

    var body: some View {
        let asleep = duration(night.rem + night.deep + night.light)
        let inBed = duration(Double(night.end - night.start) / 60)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(asleep).font(GooseStyle.blockNumber)
                    Text("\(inBed) in bed").font(GooseStyle.body).foregroundStyle(GooseStyle.onNightSoft)
                }
                Spacer(minLength: NoopMetrics.space2)
                if let efficiency = night.efficiency {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(verbatim: "\(Int(efficiency.rounded()))%").font(GooseStyle.tileNumber)
                        Text("Efficiency").font(GooseStyle.body).foregroundStyle(GooseStyle.onNightSoft)
                    }
                }
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .accessibilityElement(children: .combine)
            GooseHills(night.runs, axis: [AppClock.hourMinute(unix: night.start), AppClock.hourMinute(unix: night.end)],
                       accessibilityLabel: String(localized: "Sleep stages, \(AppClock.hourMinute(unix: night.start)) to \(AppClock.hourMinute(unix: night.end))"))
            GooseKey([.init(settingsText("REM") + " " + duration(night.rem), GooseHills.Stage.rem.color),
                      .init(settingsText("Deep") + " " + duration(night.deep), GooseHills.Stage.deep.color),
                      .init(settingsText("Light") + " " + duration(night.light), GooseHills.Stage.light.color),
                      .init(settingsText("Awake") + " " + duration(night.awake), GooseHills.Stage.awake.color)],
                     text: GooseStyle.onNight)
        }
        .foregroundStyle(GooseStyle.onNight)
        .padding(GooseStyle.blockPadding)
        .background(GooseStyle.scene(.asleep).hill,
                    in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }
}

private struct MiBandSleep: View {
    let all: MiBandReadings

    var body: some View {
        let stages = [all.deep, all.rem, all.light]
        let rows = [("Time asleep", all.asleep), ("Deep sleep", all.deep), ("REM sleep", all.rem), ("Sleep score", all.score)]
            .filter { !$0.1.points.isEmpty }
        if stages.allSatisfy({ $0.points.isEmpty }) {
            DataChartBlock(reading: all.asleep, leadsWithMean: true)
        } else {
            VStack(alignment: .leading, spacing: NoopMetrics.space4) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Asleep, average").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                    DataValue(all.asleep.mean.map(all.asleep.format))
                }
                .accessibilityElement(children: .combine)
                GooseKey([.init(settingsText("Deep"), Self.colors[0]), .init(settingsText("REM"), Self.colors[1]),
                          .init(settingsText("Light"), Self.colors[2])])
                chart(MiBandDays(stages, limit: 13))
                DataTable(heads: [settingsText("Average"), settingsText("Lowest"), settingsText("Highest")],
                          lines: rows.map { name, reading in
                    .init(name: String(localized: String.LocalizationValue(name)),
                          cells: [reading.text(reading.mean), reading.text(reading.lowest), reading.text(reading.highest)])
                })
                SettingsBody(all.asleep.note)
            }
            .gooseBlock()
        }
    }

    private static let colors = [GooseHue.rest.strong, GooseStyle.stageREM, GooseHue.rest.mid]

    private func chart(_ days: MiBandDays) -> some View {
        Canvas { ctx, size in
            let totals = days.labels.indices.map { i in days.columns.compactMap { $0[i] }.reduce(0, +) }
            let top = max(1, totals.max() ?? 1), base = size.height - 26
            let step = size.width / CGFloat(max(1, days.labels.count)), bar = max(3, min(38, step * 0.8))
            for i in days.labels.indices {
                let middle = (CGFloat(i) + 0.5) * step, tall = base * totals[i] / top
                if tall > 0 {
                    var column = ctx
                    column.clip(to: Path(roundedRect: CGRect(x: middle - bar / 2, y: base - tall, width: bar, height: tall),
                                         cornerRadius: min(bar / 2, 14), style: .continuous))
                    var y = base
                    for (part, color) in zip(days.columns, Self.colors) {
                        guard let minutes = part[i] else { continue }
                        let h = base * minutes / top
                        y -= h
                        column.fill(Path(CGRect(x: middle - bar / 2, y: y, width: bar, height: h)), with: .color(color))
                    }
                }
                MiBandAxis.draw(days.labels[i], at: middle, strong: i == days.labels.count - 1, in: &ctx, size: size)
            }
        }
        .frame(height: 190)
        .accessibilityElement()
        .accessibilityLabel("Deep, REM and light sleep each night. The table below gives the numbers.")
    }
}
