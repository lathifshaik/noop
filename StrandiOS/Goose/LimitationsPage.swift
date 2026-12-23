import SwiftUI
import StrandDesign

/// What each strap can read. Every tally and group is counted from the same rows the Mac table shows.
struct LimitationsPage: View {
    typealias Row = NoopLimitationsView.LimitRow
    typealias Mark = NoopLimitationsView.LimitState
    let rows: [Row]

    var body: some View {
        let both = rows.filter { $0.whoop4 == .full && $0.whoop5 == .full }
        let neither = rows.filter { $0.whoop4 == .none && $0.whoop5 == .none }
        let mixed = rows.filter { row in !both.contains { $0.id == row.id } && !neither.contains { $0.id == row.id } }

        DataPage(title: "Limitations", note: "What each WHOOP can read") {
            DataPair {
                LimitationsTally(name: "WHOOP 4.0", marks: rows.map(\.whoop4))
                LimitationsTally(name: "5.0 / MG", marks: rows.map(\.whoop5))
            }
            bothBlock(both)
            GooseSectionTitle("Depends on your strap")
            table(mixed)
            GooseSectionTitle("Not from the strap")
            DataPair { ForEach(neither) { row in missing(row) } }
            GooseSectionTitle("What the marks mean")
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                meaning(.full, "Read live off the strap")
                meaning(.partial, "Estimated on this phone, or experimental and dependent on firmware")
                meaning(.none, "Not from the strap")
            }
            .gooseBlock(.warm)
        }
    }

    private func bothBlock(_ both: [Row]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Both read these live").font(GooseStyle.sectionTitle).accessibilityAddTraits(.isHeader)
                Spacer(minLength: NoopMetrics.space2)
                Image(systemName: Mark.full.glyph).font(GooseStyle.name).foregroundStyle(GooseHue.charge.solid)
                    .frame(width: 40, height: 40).background(Color.white, in: Circle())
                    .accessibilityHidden(true)
            }
            DataGrid {
                ForEach(both) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: symbol(row)).font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(GooseHue.charge.strong).accessibilityHidden(true)
                        Spacer(minLength: 0)
                        Text(row.feature).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 62, maxHeight: .infinity, alignment: .leading)
                    .padding(NoopMetrics.space3)
                    .background(GooseHue.charge.pale, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .dataSolid(.charge)
    }

    private func table(_ mixed: [Row]) -> some View {
        VStack(spacing: NoopMetrics.space2) {
            HStack(spacing: 0) {
                Spacer()
                Text("4.0").frame(width: 62)
                Text("5.0/MG").frame(width: 62)
            }
            .font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
            .lineLimit(1).minimumScaleFactor(0.7)
            .accessibilityHidden(true)
            ForEach(mixed) { row in
                HStack(spacing: 0) {
                    Text(row.feature).font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    LimitationsMark(mark: row.whoop4).frame(width: 62)
                    LimitationsMark(mark: row.whoop5).frame(width: 62)
                }
                .frame(minHeight: 52)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(row.spokenFeature): WHOOP 4.0 \(row.whoop4.spoken), 5.0/MG \(row.whoop5.spoken)")
            }
        }
        .gooseBlock()
    }

    private func missing(_ row: Row) -> some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space1) {
            LimitationsMark(mark: .none, size: 36).padding(.bottom, NoopMetrics.space2)
            Text(row.feature).font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
            Text(row.spokenFeature == "Blood oxygen"
                 ? "Can be filled by importing a WHOOP or Health export." : "Neither strap reads this.")
                .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .dataQuiet(radius: GooseStyle.readingRadius)
        .accessibilityElement(children: .combine)
    }

    private func meaning(_ mark: Mark, _ words: LocalizedStringKey) -> some View {
        HStack(spacing: NoopMetrics.space3) {
            LimitationsMark(mark: mark, size: 34)
            Text(words).font(GooseStyle.body).foregroundStyle(StrandPalette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func symbol(_ row: Row) -> String {
        switch row.spokenFeature {
        case "Live heart rate":     return "heart"
        case "HRV":                 return "waveform.path.ecg"
        case "Sleep staging":       return "moon.zzz"
        case "Recovery and strain": return "battery.75percent"
        case "Stress":              return "bolt"
        case "Workout detection":   return "figure.run"
        default:                    return "checkmark"
        }
    }
}

private struct LimitationsMark: View {
    let mark: NoopLimitationsView.LimitState
    var size: CGFloat = 40

    static func fill(_ mark: NoopLimitationsView.LimitState) -> Color {
        switch mark {
        case .full:    return GooseHue.charge.solid
        case .partial: return GooseHue.warm.mid
        case .none:    return GooseHue.plain.mid
        }
    }

    var body: some View {
        Image(systemName: mark.glyph).font(.system(size: size * 0.4, weight: .bold))
            .foregroundStyle(mark == .full ? Color.white : StrandPalette.textPrimary)
            .frame(width: size, height: size)
            .background(Self.fill(mark), in: Circle())
            .accessibilityHidden(true)
    }
}

private struct LimitationsTally: View {
    let name: String
    let marks: [NoopLimitationsView.LimitState]

    var body: some View {
        let live = marks.filter { $0 == .full }, partly = marks.filter { $0 == .partial }
        let none = marks.filter { $0 == .none }
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: name).font(GooseStyle.cardTitle)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: "\(live.count)").font(GooseStyle.heroNumber).monospacedDigit()
                Text("of \(marks.count)").font(GooseStyle.cardTitle)
            }
            .lineLimit(1).minimumScaleFactor(0.5)
            Text("read live").font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 6), spacing: 5) {
                ForEach(Array((live + partly + none).enumerated()), id: \.offset) { _, mark in
                    Circle().fill(LimitationsMark.fill(mark)).aspectRatio(1, contentMode: .fit)
                }
            }
            .padding(.vertical, 10)
            Text("\(partly.count) partly, \(none.count) not at all")
                .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .frame(maxHeight: .infinity, alignment: .top)
        .gooseBlock(padding: NoopMetrics.space4)
        .accessibilityElement(children: .combine)
    }
}
