import SwiftUI
import StrandDesign

// MARK: - Automations, iPhone
//
// Two tabs over the same stored settings as the Mac screen: what the strap does on the wrist, and what
// arrives as a notification.

struct AutomationsPage: View {
    enum Tab: CaseIterable, Identifiable {
        case wrist, alerts
        var id: Self { self }
        var title: LocalizedStringKey { self == .wrist ? "On your wrist" : "Alerts" }
    }

    @State private var tab = Tab.wrist

    var body: some View {
        ScreenScaffold(title: "Automations") {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                tabs
                switch tab {
                case .wrist: AutomationsWristTab()
                case .alerts: AutomationsAlertsTab()
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var tabs: some View {
        HStack(spacing: 2) {
            ForEach(Tab.allCases) { item in
                Button { tab = item } label: {
                    Text(item.title).font(GooseStyle.button)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .foregroundStyle(tab == item ? StrandPalette.surfaceRaised : StrandPalette.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: GooseStyle.minHitTarget)
                        .background(tab == item ? StrandPalette.textPrimary : Color.clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(4)
        .background(StrandPalette.surfaceRaised, in: Capsule())
    }
}

// MARK: - On your wrist

private struct AutomationsWristTab: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var behavior: BehaviorStore
    @StateObject private var inactivity = InactivityPrefs()

    /// The gate every ambient wrist buzz checks. The Mac flips the same key on its Notifications screen.
    @AppStorage("notif.masterEnabled") private var wristAlertsMaster = false

    @AppStorage(HapticPrefs.breathing) private var breathingHaptic = true
    @AppStorage(HapticPrefs.intervals) private var intervalsHaptic = true
    @AppStorage(HapticPrefs.liveSession) private var liveSessionHaptic = true
    @AppStorage(HapticPrefs.workout) private var workoutHaptic = true

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        master
        GooseSectionTitle("When I double-tap") { AutomationsBondNote() }
        doubleTap
        GooseSectionTitle("Buzz me during")
        cues
        GooseSectionTitle("Coaching by feel")
        coaching
        GooseSectionTitle("Sitting too long")
        AutomationsSittingCard(prefs: inactivity, wristAlertsOn: wristAlertsMaster)
        GooseSectionTitle("Strap off, strap on")
        AutomationGroup {
            AutomationsShortcutField(title: "Run a Shortcut when taken off",
                                     note: "Set a Focus, pause media, mark yourself away.",
                                     text: $behavior.wristOffShortcut)
            AutomationsShortcutField(title: "Run a Shortcut when put back on",
                                     note: "Reverse the above when you return.",
                                     text: $behavior.wristOnShortcut)
        }
    }

    private var master: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            Toggle(isOn: $wristAlertsMaster) {
                Text("Wrist alerts").font(GooseStyle.headline)
            }
            .toggleStyle(AutomationSwitchStyle(onSolid: true))
            Text("The master switch for every wrist buzz (inactivity, stress, alerts). Off keeps the strap quiet no matter what else is on.")
                .font(GooseStyle.name)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(wristAlertsMaster ? Color.white : StrandPalette.textPrimary)
        .padding(GooseStyle.blockPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(wristAlertsMaster ? GooseHue.charge.solid : GooseHue.plain.pale,
                    in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }

    // MARK: Double tap

    /// iPhone apps can't lock the phone, so that action is left out here.
    private var actions: [MacActionKind] { MacActionKind.allCases.filter { $0 != .lockScreen } }

    private var doubleTap: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: NoopMetrics.space2),
                                     count: textSize.isAccessibilitySize ? 1 : 3),
                      spacing: NoopMetrics.space2) {
                ForEach(actions) { action in actionTile(action) }
            }
            if behavior.doubleTapAction == .runShortcut {
                AutomationsNameField(text: $behavior.doubleTapShortcut)
            }
            Button { model.runMacAction(behavior.doubleTapAction, shortcut: behavior.doubleTapShortcut) } label: {
                Text("Test action").frame(maxWidth: .infinity)
            }
            .buttonStyle(GooseButtonStyle())
            .disabled(behavior.doubleTapAction == .none)
            .opacity(behavior.doubleTapAction == .none ? 0.4 : 1)
            Text("Double-tap the strap to trigger an action on \(Platform.deviceNounPhrase). (The strap exposes a single double-tap gesture.)")
                .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if !model.moments.isEmpty { moments }
        }
        .gooseBlock(padding: 14)
    }

    private func actionTile(_ action: MacActionKind) -> some View {
        let on = behavior.doubleTapAction == action
        return Button { behavior.doubleTapAction = action } label: {
            VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                Image(systemName: action.symbol).font(.system(size: 20, weight: .semibold))
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Text(action.label).font(GooseStyle.name)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.7)
            }
            .padding(NoopMetrics.space3)
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
            .foregroundStyle(on ? StrandPalette.surfaceRaised : StrandPalette.textPrimary)
            .background(on ? StrandPalette.textPrimary : GooseStyle.track,
                        in: RoundedRectangle(cornerRadius: GooseStyle.cardRadius, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var moments: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent moments").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                Spacer()
                Button {
                    model.moments.removeAll()
                    UserDefaults.standard.removeObject(forKey: "moments")
                } label: {
                    Text("Clear").font(GooseStyle.button).foregroundStyle(StrandPalette.textPrimary)
                        .frame(minWidth: GooseStyle.minHitTarget, minHeight: GooseStyle.minHitTarget, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear recent moments")
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: NoopMetrics.space2, alignment: .leading)],
                      alignment: .leading, spacing: NoopMetrics.space2) {
                ForEach(Array(model.moments.suffix(5).reversed().enumerated()), id: \.offset) { _, date in
                    Text(Self.moment(date)).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, NoopMetrics.space3).padding(.vertical, 7)
                        .background(GooseHue.charge.pale, in: Capsule())
                }
            }
        }
    }

    private static func moment(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = AppClock.activeLocale
        formatter.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return "\(formatter.string(from: date)), \(AppClock.hourMinute(date))"
    }

    // MARK: Cues and coaching

    private var cues: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top),
                                 count: textSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
            AutomationsCueTile(symbol: "wind", title: "Breathing", note: "Each inhale and exhale.",
                               hue: .rest, isOn: $breathingHaptic)
            AutomationsCueTile(symbol: "timer", title: "Interval timer", note: "On each interval change.",
                               hue: .effort, isOn: $intervalsHaptic)
            AutomationsCueTile(symbol: "waveform.path.ecg", title: "Live Session",
                               note: "Coaching during a live workout session.",
                               hue: .heart, isOn: $liveSessionHaptic)
            AutomationsCueTile(symbol: "figure.run", title: "Workouts", note: "When one starts and when it saves.",
                               hue: .effort, isOn: $workoutHaptic)
        }
    }

    private var coaching: some View {
        AutomationGroup {
            AutomationSwitchRow(title: "Heart zone coaching",
                                note: "Buzz when you hit your top zone (ease off) and again when you recover. Uses your max HR from Settings.",
                                hue: .heart, isOn: $behavior.zoneCoaching)
            AutomationSwitchRow(title: "Stress check-ins",
                                note: "When a fresh, non-exercise HRV dip is detected while you're still, Goose offers a one-minute guided breath: a single confirming buzz and a dismissible card. Never an alarm, never a diagnosis.",
                                hue: .rest, isOn: $behavior.stressCheckIn)
            if behavior.stressCheckIn {
                AutomationSwitchRow(title: "Let it nudge me by itself",
                                    note: "Off means you start a breath from Breathe yourself.",
                                    hue: .rest, isOn: $behavior.stressAutoNudge)
                AutomationSwitchRow(title: "Respect quiet hours",
                                    note: "Suppress auto-nudges overnight (10pm-7am).",
                                    hue: .rest, isOn: $behavior.stressQuietHours)
                AutomationSwitchRow(title: "Use my own breathing pace",
                                    note: "Breathe at the pace your last \u{201C}find my pace\u{201D} sweep locked in, if you have one. Otherwise a calm 5.5 breaths/min.",
                                    hue: .rest, isOn: $behavior.stressUseResonancePace)
            }
        }
    }
}

/// Bonded or not, in its own view: `LiveState` changes every second and the page must not.
private struct AutomationsBondNote: View {
    @EnvironmentObject private var live: LiveState
    var body: some View {
        Text(live.bonded ? "Strap bonded" : "Strap not connected")
    }
}

private struct AutomationsCueTile: View {
    let symbol: String
    let title: LocalizedStringKey
    let note: LocalizedStringKey
    let hue: GooseHue
    @Binding var isOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            AutomationText(title: title, note: note).accessibilityHidden(true)
            Spacer(minLength: 0)
            HStack {
                Image(systemName: symbol).font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(isOn ? hue.strong : StrandPalette.textSecondary)
                    .accessibilityHidden(true)
                Spacer()
                Toggle(isOn: $isOn) { AutomationText(title: title, note: note) }
                    .toggleStyle(AutomationSwitchStyle(showsLabel: false))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 126, alignment: .leading)
        .gooseBlock(isOn ? hue : .plain, radius: GooseStyle.readingRadius, padding: 14)
    }
}

// MARK: Sitting too long

private struct AutomationsSittingCard: View {
    @ObservedObject var prefs: InactivityPrefs
    let wristAlertsOn: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            Toggle(isOn: $prefs.enabled) {
                AutomationText(title: "Inactivity reminder",
                               note: "A gentle wrist buzz when you've been sitting too long, a nudge to get up and move. Inferred from the strap's motion on each history sync, so it lags real time by a sync or two.")
            }
            .toggleStyle(AutomationSwitchStyle())
            if prefs.enabled {
                if !wristAlertsOn { masterOff }
                steppers
                Toggle(isOn: $prefs.activeHoursEnabled) { AutomationText(title: "Only during active hours") }
                    .toggleStyle(AutomationSwitchStyle())
                if prefs.activeHoursEnabled { activeHours }
            }
        }
        .gooseBlock(prefs.enabled ? .warm : .plain, radius: GooseStyle.heroRadius, padding: NoopMetrics.space4)
    }

    private var masterOff: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "bell.slash.fill").foregroundStyle(GooseHue.warm.strong).accessibilityHidden(true)
            Text("Wrist alerts are off, so this can't buzz yet. Turn on the master switch at the top of this page to let it through.")
                .font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GooseStyle.trackOnHue, in: RoundedRectangle(cornerRadius: GooseStyle.tileRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var steppers: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            AutomationsStepper(title: "Sitting for", hint: "Minutes seated before the first nudge.",
                               value: $prefs.thresholdMinutes, unit: String(localized: "min"), range: 15...120, step: 15)
            AutomationsStepper(title: "Again every", hint: "If you're still seated, buzz again this often.",
                               value: $prefs.reNudgeMinutes, unit: String(localized: "min"), range: 15...120, step: 15)
            AutomationsStepper(title: "Strength", hint: "How strong the buzz is.",
                               value: $prefs.buzzLoops, unit: "×", range: 1...4, step: 1)
        }
    }

    private var activeHours: some View {
        VStack(spacing: 10) {
            AutomationsDayBar(start: prefs.activeStartMinutes, end: prefs.activeEndMinutes)
            HStack(spacing: NoopMetrics.space2) {
                Text("From").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                DatePicker("Active hours start", selection: time($prefs.activeStartMinutes), displayedComponents: .hourAndMinute)
                Spacer(minLength: 0)
                Text("to").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                DatePicker("Active hours end", selection: time($prefs.activeEndMinutes), displayedComponents: .hourAndMinute)
            }
            .labelsHidden()
            .datePickerStyle(.compact)
            .environment(\.locale, AppClock.formattingLocale)
            .tint(StrandPalette.textPrimary)
            .frame(minHeight: GooseStyle.minHitTarget)
        }
    }

    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(get: {
            Calendar.current.date(bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60,
                                  second: 0, of: Date()) ?? Date()
        }, set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        })
    }
}

/// A number with a minus and a plus. VoiceOver gets one adjustable control instead of two buttons.
private struct AutomationsStepper: View {
    let title: LocalizedStringKey
    let hint: LocalizedStringKey
    @Binding var value: Int
    let unit: String
    let range: ClosedRange<Int>
    let step: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.6)
            GooseNumber("\(value)", unit: unit, font: GooseStyle.tileNumber)
            HStack(spacing: 2) {
                button("minus", by: -step, enabled: value > range.lowerBound)
                button("plus", by: step, enabled: value < range.upperBound)
            }
        }
        .padding(.vertical, NoopMetrics.space3)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GooseStyle.trackOnHue, in: RoundedRectangle(cornerRadius: GooseStyle.tileRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(value) \(unit)")
        .accessibilityHint(hint)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(by: step)
            case .decrement: change(by: -step)
            @unknown default: break
            }
        }
    }

    private func button(_ symbol: String, by amount: Int, enabled: Bool) -> some View {
        Button { change(by: amount) } label: {
            Image(systemName: symbol).font(GooseStyle.name)
                .foregroundStyle(StrandPalette.textPrimary)
                .frame(maxWidth: .infinity, minHeight: GooseStyle.minHitTarget)
                .background(GooseStyle.track, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    private func change(by amount: Int) {
        let next = min(range.upperBound, max(range.lowerBound, value + amount))
        if next != value { value = next }
    }
}

/// Midnight to midnight, with the active hours filled in. Hours that run past midnight wrap round.
private struct AutomationsDayBar: View {
    let start: Int
    let end: Int

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(GooseStyle.trackOnHue)
                ForEach(Array(spans.enumerated()), id: \.offset) { _, span in
                    let from = width * Double(span.0) / 1440
                    let length = width * Double(span.1 - span.0) / 1440
                    Rectangle().fill(GooseHue.warm.mid)
                        .overlay { if length > 104 && spans.count == 1 { ends } }
                        .clipShape(Capsule())
                        .frame(width: length)
                        .offset(x: from)
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: 48)
        .accessibilityHidden(true)
    }

    private var spans: [(Int, Int)] {
        start <= end ? [(start, end)] : [(0, end), (start, 1440)]
    }

    private var ends: some View {
        HStack {
            Text(AutomationClock.text(start))
            Spacer(minLength: 2)
            Text(AutomationClock.text(end))
        }
        .font(GooseStyle.noteStrong)
        .lineLimit(1).minimumScaleFactor(0.5)
        .foregroundStyle(StrandPalette.textPrimary)
        .padding(.horizontal, NoopMetrics.space2)
    }
}

// MARK: Shortcut names

private struct AutomationsShortcutField: View {
    let title: LocalizedStringKey
    let note: LocalizedStringKey
    @Binding var text: String

    var body: some View {
        AutomationRow {
            VStack(alignment: .leading, spacing: 10) {
                AutomationText(title: title, note: note).accessibilityHidden(true)
                AutomationsNameField(text: $text).accessibilityLabel(title)
            }
        }
    }
}

private struct AutomationsNameField: View {
    @Binding var text: String

    var body: some View {
        TextField("Shortcut name", text: $text)
            .font(GooseStyle.bodyStrong).foregroundStyle(StrandPalette.textPrimary)
            .submitLabel(.done)
            .padding(.horizontal, GooseStyle.blockPadding)
            .frame(minHeight: 48)
            .background(GooseStyle.track, in: Capsule())
    }
}

// MARK: - Alerts

private struct AutomationsAlertsTab: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var behavior: BehaviorStore
    @EnvironmentObject private var router: NavRouter

    @AppStorage(AppModel.cycleAwarenessKey) private var cycleAwareness = false
    @AppStorage(AppModel.cycleAwarenessHiddenKey) private var cycleHidden = false
    @AppStorage(RhythmConsent.enabledKey) private var rhythmEnabled = false

    var body: some View {
        illness
        GooseSectionTitle("Strap battery")
        battery
        GooseSectionTitle("Training")
        training
        GooseSectionTitle("Health insights")
        Text("Optional, on-device reads from your nightly signals. Each is off by default: for awareness only, never a diagnosis.")
            .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 6)
        insights
    }

    private var illness: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            Toggle(isOn: $behavior.illnessWatch) {
                Text("Watch for early-illness signs").font(GooseStyle.sectionTitle)
                    .foregroundStyle(StrandPalette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .toggleStyle(AutomationSwitchStyle())
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: NoopMetrics.space2)],
                      spacing: NoopMetrics.space2) {
                sign("heart", "Resting HR")
                sign("waveform.path.ecg", "HRV")
                sign("thermometer.medium", "Skin temp")
                sign("wind", "Breathing")
            }
            Text("Checks these against your own 28-day baseline. Needs at least 14 days of history. When two or more signals drift together you get a banner on Today and a notification, at most once a day.")
                .font(GooseStyle.body).foregroundStyle(StrandPalette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("On-device and approximate: informational only, not a diagnosis.")
                .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gooseBlock(behavior.illnessWatch ? .heart : .plain, radius: GooseStyle.heroRadius)
        .onChangeCompat(of: behavior.illnessWatch) { on in
            model.reevaluateIllness()
            if on { IllnessNotifier.requestAuthorization() }
        }
    }

    private func sign(_ symbol: String, _ name: LocalizedStringKey) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).font(GooseStyle.cardTitle).foregroundStyle(GooseHue.heart.strong)
                .frame(width: 24).accessibilityHidden(true)
            Text(name).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .padding(NoopMetrics.space3)
        .frame(minHeight: 48)
        .background(behavior.illnessWatch ? GooseStyle.trackOnHue : GooseStyle.track,
                    in: RoundedRectangle(cornerRadius: GooseStyle.tileRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var battery: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            Toggle(isOn: $behavior.batteryAlerts) {
                AutomationText(title: "Low and full battery",
                               note: "A reminder to recharge before bed when the strap drops to 15%, and a heads-up when it reaches 100%, each at most once per charge cycle.")
            }
            .toggleStyle(AutomationSwitchStyle())
            if behavior.batteryAlerts {
                batteryStrip
                Toggle(isOn: $behavior.batteryPredictiveAlerts) {
                    AutomationText(title: "Early warning",
                                   note: "An early \"recharge tonight\" heads-up when the strap has about a day of estimated runtime left, at most once per discharge cycle. Turn off to keep only the 15% warning.")
                }
                .toggleStyle(AutomationSwitchStyle())
            }
        }
        .gooseBlock(behavior.batteryAlerts ? .charge : .plain, radius: GooseStyle.heroRadius)
        .onChangeCompat(of: behavior.batteryAlerts) { on in
            if on { BatteryNotifier.requestAuthorization() }
        }
    }

    /// Where along the battery an alert comes. With the early warning on, the middle is not silent.
    private var batteryStrip: some View {
        HStack(spacing: NoopMetrics.space2) {
            Text(verbatim: "15%").foregroundStyle(StrandPalette.textPrimary)
                .frame(minWidth: 54, minHeight: 48)
                .background(GooseHue.effort.mid, in: Capsule())
            Text(behavior.batteryPredictiveAlerts ? "One early warning" : "Quiet in between")
                .font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
                .frame(maxWidth: .infinity)
            Text(verbatim: "100%").foregroundStyle(Color.white)
                .frame(minWidth: 66, minHeight: 48)
                .background(GooseHue.charge.solid, in: Capsule())
        }
        .font(GooseStyle.name)
        .lineLimit(1).minimumScaleFactor(0.6)
        .background(GooseStyle.trackOnHue, in: Capsule())
        .accessibilityHidden(true)
    }

    private var training: some View {
        AutomationGroup {
            AutomationSwitchRow(title: "Optimal strain reached",
                                note: "A nudge when your Effort reaches the low end of today's optimal strain range, worked out from your recovery. Posts after your strap syncs and Goose scores the day, not the exact second you cross it. At most once per day.",
                                hue: .effort, symbol: "flame.fill", isOn: $behavior.strainTargetNudge)
        }
        .onChangeCompat(of: behavior.strainTargetNudge) { on in
            if on {
                StrainTargetNotifier.requestAuthorization()
                // Today's target may already be met, and nothing else re-checks until the next sync.
                model.evaluateStrainTarget()
            }
        }
    }

    private var insights: some View {
        AutomationGroup {
            // Offered to the same profiles as the card in Health, so the two can't disagree.
            if model.profile.cycleAwarenessApplies {
                AutomationSwitchRow(title: "Show cycle awareness",
                                    note: "Shows the cycle-awareness card on Today and in Health. Turn off to hide it entirely. A private choice, never based on your age. You can turn it back on here any time.",
                                    hue: .rest, isOn: cycleShown)
                if !cycleHidden {
                    AutomationSwitchRow(title: "Cycle awareness",
                                        note: "Reads a coarse menstrual-cycle phase from your nightly skin temperature, entirely on \(Platform.deviceNounPhrase). Awareness only: not contraception, not a fertility predictor, not a medical service. The card appears in Health.",
                                        hue: .rest, isOn: $cycleAwareness)
                        .onChangeCompat(of: cycleAwareness) { on in
                            model.cycleAwarenessEnabled = on
                            Task { await model.refreshV5Signals() }
                        }
                }
            }
            AutomationSwitchRow(title: "Rhythm picture (experimental)",
                                note: "An experimental picture of your beat-to-beat heart timing. Not an ECG and not a diagnosis. You'll read and accept an experimental note before it shows anything.",
                                hue: .rest, isOn: $rhythmEnabled)
            if rhythmEnabled {
                Button { router.openRhythm() } label: {
                    AutomationRow(hue: .rest) {
                        AutomationText(title: "Open Rhythm").frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right").font(GooseStyle.name)
                            .foregroundStyle(StrandPalette.textPrimary).accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// Hiding the offer also stops the tracking behind it.
    private var cycleShown: Binding<Bool> {
        Binding(get: { !cycleHidden }, set: { show in
            cycleHidden = !show
            if !show {
                cycleAwareness = false
                model.cycleAwarenessEnabled = false
                Task { await model.refreshV5Signals() }
            }
        })
    }
}
