import SwiftUI
import StrandDesign
import StrandAnalytics
import WhoopStore

// MARK: - Goose Sleep
//
// `SleepView` picks the night and owns every sheet and edit; the views here only draw what they are given.

/// The Sleep tab's title row.
struct SleepPageHeader: View {
    let relative: LocalizedStringKey
    let dates: String
    let onAlarms: () -> Void
    let onCustomize: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: NoopMetrics.space2) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(Text(relative)) · \(dates)")
                    .font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
                Text("Sleep").font(GooseStyle.screenTitle).foregroundStyle(StrandPalette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: NoopMetrics.space2)
            GooseIconButton(symbol: "alarm", label: "Alarms", action: onAlarms)
            GooseIconButton(symbol: "list.bullet", label: "Customize Sleep", action: onCustomize)
        }
    }
}

/// The night on one dark card: the sleeping character, how long, when, the Rest score and the stages.
struct SleepNightCard: View {
    let night: Night
    /// False when the wearer has hidden the Stages section.
    let showsStages: Bool
    let score: Double?
    let word: String?
    let scoreSource: LocalizedStringKey
    let nightSource: String
    /// nil when there is no night in that direction.
    let onOlder: (() -> Void)?
    let onNewer: (() -> Void)?
    /// nil when there is no stored night to edit.
    let onEdit: (() -> Void)?
    /// Why this block was picked as the main sleep.
    let reason: String?

    @EnvironmentObject private var repo: Repository
    @AppStorage(GooseCharacter.storageKey) private var characterRaw = GooseCharacter.goose.rawValue
    @State private var showsReason = false

    private var hasStages: Bool { night.stages.asleep > 0 }

    var body: some View {
        let character = GooseCharacter.resolve(characterRaw)
        VStack(spacing: 0) {
            CharacterScene(character: character, pose: .named(.asleep, for: character), mood: .asleep,
                           height: 226, characterWidth: 234)
                .overlay(alignment: .bottom) { arrows }
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                figures
                if showsStages {
                    if hasStages {
                        SleepStageChart(night: night).padding(.top, NoopMetrics.space2)
                        Text(SleepView.stageSubtitle(night, in: repo)).fixedSize(horizontal: false, vertical: true)
                        SleepCaveats(night: night, title: GooseStyle.onNight, text: GooseStyle.onNightSoft,
                                     fill: GooseStyle.onNight.opacity(0.08))
                    } else {
                        Text("\(GooseText.duration(windowMinutes)) in bed")
                        Text("No stage data recorded for this night.")
                    }
                }
                Text("Night recorded by \(nightSource)")
                actions
                if showsReason, let reason {
                    Text(reason).foregroundStyle(GooseStyle.onNight).fixedSize(horizontal: false, vertical: true)
                }
                if onOlder == nil {
                    Text("No earlier night stored yet. Earlier nights sync in the morning.")
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .font(GooseStyle.caption)
            .foregroundStyle(GooseStyle.onNightSoft)
            .padding(.top, 6)
            .padding([.horizontal, .bottom], GooseStyle.blockPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(GooseStyle.scene(.asleep).hill)
        .clipShape(RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
        .onChange(of: night.session.startTs) { showsReason = false }
    }

    private var windowMinutes: Double { Double(night.session.endTs - night.session.effectiveStartTs) / 60 }

    // MARK: Figures

    private var figures: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: NoopMetrics.space3) {
                asleep
                Spacer(minLength: 0)
                rest(.trailing)
            }
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                asleep
                rest(.leading)
            }
        }
    }

    private var asleep: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(hasStages ? GooseText.duration(night.stages.asleep) : "–")
                .font(StrandFont.number(44, weight: .heavy)).foregroundStyle(GooseStyle.onNight)
            Text("\(night.onsetText) to \(night.wakeText)").font(GooseStyle.body)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(hasStages
            ? Text("Asleep \(GooseText.duration(night.stages.asleep)), \(night.onsetText) to \(night.wakeText)")
            : Text("\(night.onsetText) to \(night.wakeText)"))
    }

    private func rest(_ side: HorizontalAlignment) -> some View {
        VStack(alignment: side, spacing: 0) {
            Text(score.map { "\(Int($0.rounded()))" } ?? "–")
                .font(StrandFont.number(36, weight: .heavy)).foregroundStyle(GooseStyle.onNight)
            Text("Rest score").font(GooseStyle.body)
            if let word {
                Text("\(word) · \(Text(scoreSource))").font(GooseStyle.label)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Controls

    private var arrows: some View {
        HStack {
            arrow("chevron.left", "Previous night", onOlder)
            Spacer()
            arrow("chevron.right", "Next night", onNewer)
        }
        .padding(.horizontal, NoopMetrics.space3)
        .padding(.bottom, NoopMetrics.space5)
    }

    private func arrow(_ symbol: String, _ label: LocalizedStringKey, _ action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Image(systemName: symbol).font(GooseStyle.button).foregroundStyle(GooseStyle.onNight)
                .frame(width: GooseStyle.minHitTarget, height: GooseStyle.minHitTarget)
                .background(GooseStyle.onNight.opacity(0.14), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .opacity(action == nil ? 0.35 : 1)
        .disabled(action == nil)
        .accessibilityLabel(label)
    }

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: NoopMetrics.space2) { buttons }
            VStack(alignment: .leading, spacing: NoopMetrics.space2) { buttons }
        }
    }

    @ViewBuilder private var buttons: some View {
        if let onEdit {
            let edited = night.editTarget?.userEdited == true
            Button(action: onEdit) {
                Label(edited ? "Times edited" : "Edit times", systemImage: edited ? "pencil.circle.fill" : "pencil")
            }
            .buttonStyle(SleepNightButton())
            .accessibilityLabel(edited ? "Edit sleep times (edited)" : "Edit sleep times")
        }
        if reason != nil {
            Button { showsReason.toggle() } label: { Label("Why this sleep?", systemImage: "info.circle") }
                .buttonStyle(SleepNightButton())
                .accessibilityLabel("Why this is your main sleep")
        }
    }
}

private struct SleepNightButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(GooseStyle.label)
            .lineLimit(1)
            .foregroundStyle(GooseStyle.onNight)
            .padding(.horizontal, 14)
            .frame(minHeight: GooseStyle.minHitTarget)
            .background(GooseStyle.onNight.opacity(configuration.isPressed ? 0.24 : 0.14), in: Capsule())
            .contentShape(Capsule())
    }
}

/// The same night without the character or the controls, for a page that only shows it.
struct SleepStagesBlock: View {
    let night: Night
    @EnvironmentObject private var repo: Repository

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            VStack(alignment: .leading, spacing: 0) {
                Text(GooseText.duration(night.stages.asleep)).font(GooseStyle.blockNumber)
                    .foregroundStyle(GooseStyle.onNight)
                Text("\(night.onsetText) to \(night.wakeText)").font(GooseStyle.body)
            }
            .accessibilityElement(children: .combine)
            SleepStageChart(night: night)
            Text(SleepView.stageSubtitle(night, in: repo)).fixedSize(horizontal: false, vertical: true)
            SleepCaveats(night: night, title: GooseStyle.onNight, text: GooseStyle.onNightSoft,
                         fill: GooseStyle.onNight.opacity(0.08))
        }
        .font(GooseStyle.caption)
        .foregroundStyle(GooseStyle.onNightSoft)
        .padding(GooseStyle.blockPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GooseStyle.scene(.asleep).hill,
                    in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }
}
