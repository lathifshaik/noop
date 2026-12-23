import SwiftUI
import StrandDesign

// MARK: - Goose Journal: the page
//
// Reads and writes the same native journal rows, under the same day keys, as the journal inside Insights.
// `JournalBlocks` draws it in both places.

struct JournalPage: View {
    @EnvironmentObject private var repo: Repository
    @EnvironmentObject private var router: NavRouter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var importedQuestions: [String] = []
    @State private var answers: [String: Bool] = [:]
    @State private var numericAnswers: [String: Double] = [:]
    /// The day `answers` belong to. Another day's answers are never shown while its own are being read.
    @State private var answersDay: Int?
    @State private var loaded = false
    @State private var dayOffset = 0
    @State private var editing = false
    /// Re-read when the date changes, so yesterday's answers never stay under "Today".
    @State private var today = Repository.localDayKey(Date())

    private struct LoadKey: Equatable {
        let seq: Int
        let today: String
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                header
                if loaded {
                    let ready = answersDay == dayOffset
                    JournalBlocks(importedQuestions: importedQuestions, answers: ready ? answers : [:],
                                  numericAnswers: ready ? numericAnswers : [:],
                                  dayOffset: $dayOffset, editing: $editing, onChanged: changed)
                    insightsLink
                } else {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 240)
                }
            }
            .padding(.horizontal, NoopMetrics.space4)
            .padding(.bottom, NoopMetrics.space10)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(StrandPalette.surfaceBase.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task(id: LoadKey(seq: repo.refreshSeq, today: today)) {
            let imported = await repo.importedJournalEntries()
            importedQuestions = NSOrderedSet(array: imported.map(\.question)).array as? [String] ?? []
            await loadDay()
            loaded = true
        }
        .onAppear {
            today = Repository.localDayKey(Date())
            // The day a tapped bar on Today asked for, used once.
            if let day = router.pendingJournalDayOffset {
                dayOffset = day
                router.pendingJournalDayOffset = nil
            }
            // Also on the way back from Insights, where answers can change too.
            Task { await loadDay() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = Repository.localDayKey(Date()) }
        }
    }

    private var header: some View {
        HStack(spacing: NoopMetrics.space3) {
            GooseIconButton(symbol: "chevron.left", label: "Back") { dismiss() }
            Text("Journal").font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            JournalEditButton(editing: $editing)
        }
        .padding(.top, NoopMetrics.space4)
    }

    /// The journal used to open inside Insights, so the mood check-in, caffeine log and results stay one tap away.
    private var insightsLink: some View {
        NavigationLink {
            InsightsView().toolbar(.visible, for: .navigationBar)
        } label: {
            HStack(spacing: NoopMetrics.space3) {
                GooseSpot("chart.bar.fill", hue: .charge, size: GooseStyle.minHitTarget)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Insights").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                    Text("Log your mood and caffeine, and see what your habits do to your scores.")
                        .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
            }
            .gooseBlock(padding: NoopMetrics.space4)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func changed() {
        // Insights keeps its last load until the next sync, and these answers feed it.
        repo.insightsCache = nil
        Task { await loadDay() }
    }

    private func loadDay() async {
        let offset = dayOffset, key = JournalDay.key(offset)
        let yesNo = await repo.nativeJournalAnswers(day: key)
        let numbers = await repo.nativeJournalNumeric(day: key)
        guard offset == dayOffset else { return }
        answers = yesNo
        numericAnswers = numbers
        answersDay = offset
    }
}

struct JournalEditButton: View {
    @Binding var editing: Bool

    var body: some View {
        Button(editing ? "Done" : "Edit") { withAnimation(.easeOut(duration: 0.2)) { editing.toggle() } }
            .buttonStyle(GooseButtonStyle(filled: editing))
    }
}

/// A day as the journal counts it: days back from today, with -1 for tomorrow.
enum JournalDay {
    /// Posted after an answer is saved or cleared, so the Today card can catch up without a sync.
    static let answersChanged = Notification.Name("noop.journal.answersChanged")

    static func date(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
    }

    static func key(_ offset: Int) -> String { Repository.localDayKey(date(offset)) }

    static func name(_ offset: Int) -> String {
        switch offset {
        case -1: return String(localized: "Tomorrow")
        case 0:  return String(localized: "Today")
        case 1:  return String(localized: "Yesterday")
        default: return String(localized: "\(offset) days ago")
        }
    }
}

// MARK: - The week

/// Seven days, oldest first: a tick where something is logged, a plus where nothing is.
struct JournalWeekStrip: View {
    let logged: Set<String>
    /// The day being answered, drawn darkest. nil when nothing is selected.
    let selected: Int?
    let pick: (Int) -> Void

    static let offsets = Array((0...6).reversed())

    var body: some View {
        HStack(alignment: .top, spacing: 3) {
            ForEach(Self.offsets, id: \.self) { offset in
                let isLogged = logged.contains(JournalDay.key(offset)), chosen = offset == selected
                Button { pick(offset) } label: {
                    VStack(spacing: 6) {
                        Image(systemName: isLogged ? "checkmark" : "plus")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(chosen || isLogged ? Color.white : GooseStyle.onScene)
                            .frame(width: 44, height: 44)
                            .background(chosen ? GooseStyle.onScene : isLogged ? GooseHue.rest.solid : .white, in: Circle())
                        Text(offset == 0 ? String(localized: "Today")
                             : JournalDay.date(offset).formatted(.dateTime.weekday(.narrow)))
                            .font(.system(.footnote, weight: chosen || offset == 0 ? .heavy : .semibold))
                            .foregroundStyle(GooseStyle.onScene)
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(offset < 2 ? JournalDay.name(offset)
                                    : JournalDay.date(offset).formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .accessibilityValue(isLogged ? Text("Logged") : Text("Nothing logged"))
                .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    /// What there is to do, in the words the Today card has always used.
    static func advice(_ logged: Set<String>) -> String {
        if !logged.contains(JournalDay.key(0)) { return String(localized: "Log today's journal") }
        return offsets.contains { !logged.contains(JournalDay.key($0)) } ? String(localized: "Tap a day to catch up")
            : String(localized: "Logged today")
    }
}

/// The week on its lilac block, with the character beside the count.
struct JournalWeekBlock: View {
    /// nil until it has been read.
    let logged: Set<String>?
    let selected: Int
    let pick: (Int) -> Void

    @AppStorage(GooseCharacter.storageKey) private var characterRaw = GooseCharacter.goose.rawValue
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Last 7 days").font(GooseStyle.name)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(logged.map { "\($0.count)" } ?? "–").font(GooseStyle.heroNumber).monospacedDigit()
                        Text("logged").font(GooseStyle.factNumber)
                    }
                    .lineLimit(1).minimumScaleFactor(0.5)
                    if let logged {
                        Text(JournalWeekStrip.advice(logged)).font(GooseStyle.body).foregroundStyle(GooseStyle.onSceneSoft)
                    }
                }
                .foregroundStyle(GooseStyle.onScene)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                if !typeSize.isAccessibilitySize {
                    CharacterView(.resolve(characterRaw), mood: .steady).frame(width: 118)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 4)
            JournalWeekStrip(logged: logged ?? [], selected: selected, pick: pick)
        }
        .padding(.horizontal, 14)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .background(GooseStyle.scene(.party).sky, in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }
}

/// The journal's place on Today: the week, one line about it, and a way in. Tapping a day opens that day.
struct JournalTodayBlock: View {
    let logged: Set<String>
    let open: (Int?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            Button { open(nil) } label: {
                HStack(spacing: NoopMetrics.space2) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Journal").font(GooseStyle.sectionTitle).foregroundStyle(GooseStyle.onScene)
                        Text(JournalWeekStrip.advice(logged)).font(GooseStyle.body).foregroundStyle(GooseStyle.onSceneSoft)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(GooseStyle.label).foregroundStyle(GooseStyle.onScene)
                }
                .padding(.horizontal, 4)
                .frame(minHeight: GooseStyle.minHitTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Open journal")
            JournalWeekStrip(logged: logged, selected: nil) { open($0) }
        }
        .padding(14)
        .background(GooseStyle.scene(.party).sky, in: RoundedRectangle(cornerRadius: GooseStyle.blockRadius, style: .continuous))
    }
}
