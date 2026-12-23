import SwiftUI
import StrandDesign
import StrandAnalytics
import WhoopStore

// MARK: - Lift Log: the blocks on the page

/// The program touched most recently, ready to start.
struct LiftHeroProgram: View {
    let program: LiftProgramRow
    let running: Bool
    let start: () -> Void
    let edit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LiftBarbell()
            Text(program.name).font(.system(.largeTitle, weight: .heavy))
                .lineLimit(3).minimumScaleFactor(0.7)
                .padding(.top, NoopMetrics.space4)
                .accessibilityAddTraits(.isHeader)
            if let note = program.note, !note.isEmpty {
                Text(note).font(GooseStyle.name).lineLimit(3)
            }
            LiftButtonPair {
                Button(running ? "Running" : "Start", action: start)
                    .buttonStyle(LiftButtonStyle(kind: .ink))
                    .accessibilityLabel(running ? "Running" : "Start this program")
                Button("Edit", action: edit).buttonStyle(LiftButtonStyle(kind: .paper))
            }
            .padding(.top, NoopMetrics.space4)
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GooseHue.effort.solid, in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }
}

/// Every other program: tap the words to edit, the button to start.
struct LiftProgramTile: View {
    let program: LiftProgramRow
    let hue: GooseHue
    let running: Bool
    let start: () -> Void
    let edit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.rowSpacing) {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(program.name).font(GooseStyle.factNumber).foregroundStyle(StrandPalette.textPrimary)
                        .lineLimit(3).minimumScaleFactor(0.8)
                    if let note = program.note, !note.isEmpty {
                        Text(note).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary).lineLimit(3)
                    }
                    Spacer(minLength: NoopMetrics.space2)
                    Text("Tap to edit").font(GooseStyle.unit).foregroundStyle(StrandPalette.textPrimary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button(running ? "Running" : "Start", action: start)
                .buttonStyle(LiftButtonStyle(height: 44))
                .accessibilityLabel(running ? "Running" : "Start this program")
        }
        .frame(minHeight: 140)
        .gooseBlock(hue, radius: GooseStyle.readingRadius, padding: 16)
    }
}

/// The week's sets as plates on a bar, one bar a muscle.
struct LiftWeekBlock: View {
    let counts: [LiftMuscle: Double]

    var body: some View {
        let floor = LiftMetrics.ReferenceDose.hypertrophyMinimumSetsPerWeek
        let ordered = LiftMuscle.ordered.filter { (counts[$0] ?? 0) > 0 }
        let slots = LiftPlates.slots(for: ordered.map { counts[$0] ?? 0 })
        VStack(alignment: .leading, spacing: 2) {
            ForEach(ordered, id: \.self) { muscle in
                let sets = counts[muscle] ?? 0
                LiftPlates(name: muscle.displayName, sets: sets, slots: slots, floor: floor,
                           spoken: sets >= floor
                               ? String(localized: "\(muscle.displayName): \(LiftFormat.trim(sets)) sets, at or above the weekly floor of \(LiftFormat.trim(floor))")
                               : String(localized: "\(muscle.displayName): \(LiftFormat.trim(sets)) sets, below the weekly floor of \(LiftFormat.trim(floor))"))
            }
            GooseKey([.init(String(localized: "\(LiftFormat.trim(floor)) or more"), GooseHue.effort.strong),
                      .init(String(localized: "Under \(LiftFormat.trim(floor))"), GooseHue.effort.mid)])
                .padding(.vertical, NoopMetrics.space2)
            LiftCaption("Counted from the muscles you assigned each exercise. Direct sets count once, indirect ones half. The black tick is about 4 sets a week. Below that, studies across groups of people stop reliably detecting growth. It is a research reference, not a target for you. Above it gains continue with strongly diminishing returns and no clear ceiling, so there is no \"full\".")
        }
        .gooseBlock()
    }
}

/// A finished session: its day as a tile, its name, and when it began.
struct LiftHistoryRow: View {
    let session: LiftSessionRow
    let hue: GooseHue

    var body: some View {
        let date = Date(timeIntervalSince1970: TimeInterval(session.startTs))
        HStack(spacing: NoopMetrics.space3) {
            VStack(spacing: 0) {
                Text(date.formatted(.dateTime.day())).font(GooseStyle.factNumber).monospacedDigit()
                Text(date.formatted(.dateTime.month(.abbreviated))).font(GooseStyle.unit)
            }
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .padding(NoopMetrics.space1)
            .frame(minWidth: 58, minHeight: 62)
            .background(hue.pale, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(session.programName ?? String(localized: "Session")).font(GooseStyle.name)
                Text("\(date.formatted(.dateTime.weekday(.wide))), \(date.formatted(date: .omitted, time: .shortened))")
                    .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold))
                .foregroundStyle(StrandPalette.textSecondary)
                .accessibilityHidden(true)
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .gooseBlock(.plain, radius: GooseStyle.readingRadius, padding: 12)
        .accessibilityElement(children: .combine)
    }
}

/// A block that says a section has nothing in it yet.
struct LiftEmptyBlock: View {
    var title: LocalizedStringKey?
    let text: LocalizedStringKey

    var body: some View {
        HStack(spacing: NoopMetrics.space3) {
            GooseEmptyMark()
            VStack(alignment: .leading, spacing: 2) {
                if let title { Text(title).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary) }
                LiftCaption(text)
            }
        }
        .gooseBlock()
        .accessibilityElement(children: .combine)
    }
}
