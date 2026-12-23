import SwiftUI
import StrandDesign
import StrandAnalytics

/// "Your data, fused" on iPhone: which source won each reading, coloured by source. Readings the sources
/// disagree on open out in full, every value side by side; nothing is averaged.
struct DataFusedPage: View {
    let record: FusedRecord
    let dayLabel: String
    let isMultiSource: Bool

    @AppStorage(UnitPrefs.systemKey) private var unitSystemRaw = UnitSystem.metric.rawValue
    @AppStorage(UnitPrefs.temperatureKey) private var temperatureRaw = ""

    var body: some View {
        let temperature = UnitPrefs.resolveTemperature(system: UnitSystem(rawValue: unitSystemRaw) ?? .metric,
                                                       override: temperatureRaw)
        // With one source there is nothing to disagree with, so its record stays plain.
        let conflicts = isMultiSource ? record.rows.filter { $0.point.agreement == .conflict } : []
        let calm = record.rows.filter { row in !conflicts.contains { $0.id == row.id } }

        DataPage(title: "Your data, fused") {
            opening
            if record.rows.isEmpty {
                SettingsWords(title: settingsText("Nothing to fuse yet"),
                              note: settingsText("Import a WHOOP export, Apple Health or a second band and your best-sourced record builds here, on this device."))
                    .dataQuiet()
            } else {
                if isMultiSource {
                    DataFusedWins(rows: record.rows)
                    owner
                }
                ForEach(conflicts) { DataFusedConflict(row: $0, temperature: temperature) }
                DataGrid {
                    ForEach(calm.filter { !$0.isWide }) {
                        DataFusedTile(row: $0, temperature: temperature, showsSource: isMultiSource)
                    }
                }
                ForEach(calm.filter(\.isWide)) {
                    DataFusedWide(row: $0, temperature: temperature, showsSource: isMultiSource)
                }
            }
            HStack(alignment: .center, spacing: NoopMetrics.space3) {
                GooseSpot("lock", hue: .plain, size: 40)
                SettingsWords(title: settingsText("Fused on this device"),
                              note: settingsText("Nothing leaves it: no account, no cloud."))
            }
            .gooseBlock()
            .accessibilityElement(children: .combine)
            SettingsNote(settingsText("NOOP picks the best-sourced number and shows you where each came from. It's for wellness and curiosity. It doesn't diagnose or replace medical advice."))
        }
    }

    private var opening: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space1) {
            Text(isMultiSource
                 ? "The best signal for each reading, from \(record.contributingSourceCount) sources"
                 : "Your record, on this device")
                .font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("\(dayLabel). Everything stays on this device.")
                .font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, NoopMetrics.space1)
    }

    /// The day's scores have one owner. Said only when there is more than one source to wonder about.
    private var owner: some View {
        HStack(spacing: NoopMetrics.space3) {
            GooseSpot(record.dayOwner == nil ? "hourglass" : "checkmark",
                      hue: record.dayOwner?.gooseHue ?? .plain, size: 38)
            Group {
                if let owner = record.dayOwner {
                    Text("Today's scores are owned by \(owner.displayName.gooseNamed)")
                } else {
                    Text("Scores still calibrating, no single day-owner yet")
                }
            }
            .font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .gooseBlock(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

private extension FusionSource {
    var gooseHue: GooseHue {
        switch self {
        case .whoopImport:   return .charge
        case .noopComputed:  return .rest
        case .appleHealth:   return .heart
        case .healthConnect: return .breath
        case .xiaomiBand:    return .effort
        case .nutritionCsv:  return .warm
        case .localCache:    return .plain
        }
    }
}

private extension FusedRow {
    var isWide: Bool {
        switch MetricArbitrationPolicy.kind(forKey: point.metric) {
        case .sleep, .calories: return true
        default: return false
        }
    }

    func text(_ value: Double, _ temperature: TemperatureUnit) -> String {
        FusionFormat.value(value, metricKey: point.metric, temperature: temperature)
    }

    /// The same words split into a big number and a small unit. A duration keeps its own h and m.
    func split(_ value: Double, _ temperature: TemperatureUnit) -> (String, String?) {
        let words = text(value, temperature)
        guard MetricArbitrationPolicy.kind(forKey: point.metric) != .sleep,
              let gap = words.lastIndex(where: \.isWhitespace) else { return (words, nil) }
        return (String(words[..<gap]), String(words[words.index(after: gap)...]))
    }
}

private struct DataFusedSourceTag: View {
    let source: FusionSource
    var body: some View {
        DataTag(source.displayName.gooseNamed, fill: source.gooseHue.solid, ink: .white)
    }
}

/// How many readings each source won, as one bar cut to size.
private struct DataFusedWins: View {
    let rows: [FusedRow]

    var body: some View {
        let wins = Dictionary(grouping: rows, by: \.point.winningSource).map { ($0.key, $0.value.count) }
            .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.displayName < $1.0.displayName }
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { geo in
                let room = geo.size.width - CGFloat(wins.count - 1) * 6 - CGFloat(wins.count) * 40
                HStack(spacing: 6) {
                    ForEach(wins, id: \.0) { source, count in
                        Text(verbatim: "\(count)").font(GooseStyle.blockNumber).foregroundStyle(Color.white)
                            .minimumScaleFactor(0.5)
                            .frame(width: 40 + max(0, room) * CGFloat(count) / CGFloat(max(1, rows.count)), height: 76)
                            .background(source.gooseHue.solid, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                }
            }
            .frame(height: 76)
            GooseKey(wins.map { .init($0.0.displayName.gooseNamed, $0.0.gooseHue.solid) })
                .padding(.horizontal, NoopMetrics.space1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Readings won by each source")
        .accessibilityValue(wins.map { "\($0.0.displayName.gooseNamed) \($0.1)" }.joined(separator: ", "))
    }
}

private struct DataFusedTile: View {
    let row: FusedRow
    let temperature: TemperatureUnit
    let showsSource: Bool

    var body: some View {
        let number = row.split(row.point.value, temperature)
        VStack(alignment: .leading, spacing: 0) {
            Text(LocalizedStringKey(row.label)).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            GooseNumber(number.0, unit: number.1)
            if showsSource {
                Spacer(minLength: NoopMetrics.space4)
                DataFusedSourceTag(source: row.point.winningSource)
                DataFusedWhy(row: row, temperature: temperature).padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, minHeight: showsSource ? 158 : 62, maxHeight: .infinity, alignment: .topLeading)
        .gooseBlock(row.point.winningSource.gooseHue, radius: GooseStyle.readingRadius, padding: 15)
        .accessibilityElement(children: .combine)
    }
}

/// Why this source won, and what the second one says.
private struct DataFusedWhy: View {
    let row: FusedRow
    let temperature: TemperatureUnit

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let reason = row.point.contributors.first?.reason {
                Text(reason.leadingCapital).foregroundStyle(StrandPalette.textSecondary)
            }
            if let other = row.point.contributors.dropFirst().first {
                let value = row.text(other.value, temperature), name = other.source.displayName.gooseNamed
                switch row.point.agreement {
                case .agree: Text("\(name) agrees: \(value)").foregroundStyle(StrandPalette.textPrimary)
                case .minorDelta:
                    Text("Differs slightly").fontWeight(.semibold).foregroundStyle(StrandPalette.textPrimary)
                    Text(verbatim: "\(name): \(value)").foregroundStyle(StrandPalette.textPrimary)
                case .single, .conflict: EmptyView()
                }
            }
        }
        .font(GooseStyle.caption)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct DataFusedWide: View {
    let row: FusedRow
    let temperature: TemperatureUnit
    let showsSource: Bool

    var body: some View {
        let number = row.split(row.point.value, temperature)
        HStack(alignment: .bottom, spacing: NoopMetrics.space3) {
            VStack(alignment: .leading, spacing: 0) {
                Text(LocalizedStringKey(row.label)).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                GooseNumber(number.0, unit: number.1)
            }
            Spacer(minLength: 0)
            if showsSource {
                VStack(alignment: .leading, spacing: 6) {
                    DataFusedSourceTag(source: row.point.winningSource)
                    DataFusedWhy(row: row, temperature: temperature)
                }
            }
        }
        .gooseBlock(row.point.winningSource.gooseHue)
        .accessibilityElement(children: .combine)
    }
}

/// A reading the sources disagree on: every value, which one is in use, and why.
private struct DataFusedConflict: View {
    let row: FusedRow
    let temperature: TemperatureUnit

    var body: some View {
        let number = row.split(row.point.value, temperature)
        let sources = row.point.contributors
        // Bars only make sense from zero up; a signed skin temperature is left to its numbers.
        let top = sources.allSatisfy { $0.value > 0 } ? sources.map(\.value).max() : nil
        VStack(alignment: .leading, spacing: NoopMetrics.space4) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(LocalizedStringKey(row.label)).font(GooseStyle.name)
                    GooseNumber(number.0, unit: number.1)
                }
                Spacer(minLength: NoopMetrics.space2)
                DataTag(settingsText("Sources differ"), fill: GooseHue.warm.mid)
            }
            .foregroundStyle(StrandPalette.textPrimary)
            .accessibilityElement(children: .combine)
            ForEach(Array(sources.enumerated()), id: \.offset) { index, item in
                contributor(item, isUsed: index == 0, top: top)
            }
            if let winner = sources.first {
                SettingsBody(settingsText("NOOP shows the \(winner.source.displayName) reading because it \(winner.reason) for this metric: a higher-trust source here, not a verdict that the others are wrong."))
            }
        }
        .gooseBlock()
    }

    private func contributor(_ item: ContributingSource, isUsed: Bool, top: Double?) -> some View {
        let value = row.text(item.value, temperature), name = item.source.displayName.gooseNamed
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: NoopMetrics.space2) {
                Text(verbatim: name).font(GooseStyle.cardTitle)
                if isUsed {
                    DataTag(settingsText("Using"), fill: StrandPalette.textPrimary, ink: StrandPalette.surfaceRaised)
                }
                Spacer(minLength: NoopMetrics.space2)
                Text(verbatim: value).font(GooseStyle.factNumber).monospacedDigit()
            }
            .foregroundStyle(StrandPalette.textPrimary)
            .lineLimit(1).minimumScaleFactor(0.6)
            if let top { GooseCompareBar(item.value / top, color: item.source.gooseHue.solid, height: 30) }
            Text(item.reason.leadingCapital).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isUsed ? "\(name), \(value), in use" : "\(name), \(value)")
        .accessibilityHint(item.reason)
    }
}

private extension String {
    var leadingCapital: String { prefix(1).uppercased() + dropFirst() }
}
