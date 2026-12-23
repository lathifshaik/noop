import SwiftUI
import StrandDesign
import StrandAnalytics

// MARK: - Goose settings: the top page

/// Settings from the top, or straight on one group. Both can reach every other settings page.
struct SettingsRoot: View {
    let model: AppModel
    let section: SettingsGroup?
    @State private var showAppleWatchSetup = false

    var body: some View {
        Group {
            if let section { page(section) } else { SettingsHomePage(model: model) }
        }
        // Values, not views, so tapping the tab again can take them off its path (#198).
        .navigationDestination(for: SettingsGroup.self) { group in
            page(group)
                .background(StrandPalette.surfaceBase.ignoresSafeArea())
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showAppleWatchSetup) {
            AppleWatchSetupView(onClose: { showAppleWatchSetup = false })
        }
    }

    @ViewBuilder private func page(_ group: SettingsGroup) -> some View {
        switch group {
        case .you:        SettingsYouPage(model: model)
        case .strap:      SettingsStrapPage(model: model)
        case .look:       SettingsLookPage()
        case .units:      SettingsUnitsPage()
        case .lockScreen: SettingsLockScreenPage()
        case .extras:     SettingsExtrasPage()
        case .scores:     SettingsScoresPage(model: model)
        case .backup:     SettingsBackupPage(model: model)
        case .storage:    StorageView()
        case .backupSync: BackupSyncView()
        case .testCentre: TestCentreView()
        case .appleWatch: AppleWatchAboutView(onStartSetup: { showAppleWatchSetup = true })
        case .iphone:     SettingsIPhonePage()
        }
    }
}

struct SettingsHomePage: View {
    let model: AppModel
    @State private var showScoringGuide = false
    @State private var showHowItWorks = false

    var body: some View {
        SettingsPage(settingsText("Settings")) {
            SettingsYouBlock()
            SettingsStrapBlock(model: model)
            SettingsTiles()
            SettingsStreak(repo: model.repo)
            help
            SettingsAbout()
        }
        .sheet(isPresented: $showScoringGuide) {
            ScoringGuideView(onClose: { showScoringGuide = false })
        }
        .sheet(isPresented: $showHowItWorks) {
            HowNoopWorksView(onClose: { showHowItWorks = false })
        }
    }

    @ViewBuilder private var help: some View {
        GooseSectionTitle("Help")
        SettingsRows {
            Button { showHowItWorks = true } label: {
                SettingsGoRow(title: settingsText("How NOOP works"),
                              note: settingsText("Sleep sorting, scores, recording, and where your numbers come from."),
                              symbol: "lightbulb")
            }
            Button { showScoringGuide = true } label: {
                SettingsGoRow(title: settingsText("How your scores work"),
                              note: settingsText("Charge, Effort and Rest (and how they differ from WHOOP)."),
                              symbol: "star")
            }
            NavigationLink(value: SettingsGroup.appleWatch) {
                SettingsGoRow(title: settingsText("About Apple Watch data"),
                              note: settingsText("Use NOOP with just an Apple Watch. What it's great at, and where it's lighter than a strap."),
                              symbol: "applewatch")
            }
            NavigationLink(value: SettingsGroup.testCentre) {
                SettingsGoRow(title: settingsText("Test Centre"),
                              note: settingsText("Turn on a test for the thing that's wrong, wear the strap, then tap Report. Your strap log, recalibrate, scheduled export and experimental probes all live here too."),
                              symbol: "stethoscope")
            }
            NavigationLink(value: SettingsGroup.iphone) {
                SettingsGoRow(title: settingsText("Using NOOP on iPhone"),
                              note: settingsText("Re-signing, restarts, Bluetooth limits, and diagnostics for a bug report."),
                              symbol: "iphone")
            }
        }
        .buttonStyle(SettingsPressStyle())
    }
}

// MARK: You

private struct SettingsYouBlock: View {
    @EnvironmentObject private var profile: ProfileStore
    @AppStorage(UnitPrefs.systemKey) private var unitSystemRaw = UnitSystem.metric.rawValue

    var body: some View {
        NavigationLink(value: SettingsGroup.you) {
            VStack(spacing: 14) {
                HStack(spacing: NoopMetrics.space3) {
                    SettingsAvatar(size: 64)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("You").font(GooseStyle.tileNumber).foregroundStyle(StrandPalette.textPrimary)
                        Text(summary).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(GooseStyle.cardTitle)
                        .foregroundStyle(StrandPalette.textPrimary)
                }
                HStack(spacing: NoopMetrics.space2) {
                    GooseFact("Max heart rate", value: "\(profile.hrMax)", unit: settingsText("bpm"))
                    GooseFact("Heart zones", value: profile.hasCustomHRZones
                              ? settingsText("Custom") : settingsText("Default"))
                }
            }
            .gooseBlock(.heart, radius: GooseStyle.heroRadius)
        }
        .buttonStyle(LiquidPressStyle())
        .accessibilityElement(children: .combine)
    }

    private var summary: String {
        let imperial = unitSystemRaw == UnitSystem.imperial.rawValue
        return [String(localized: "\(profile.age) years"),
                SettingsMeasure.height(profile.heightCm, imperial: imperial),
                SettingsMeasure.weight(profile.weightKg, imperial: imperial)].joined(separator: ", ")
    }
}

/// The wearer's photo, or a person on the heart colour until there is one.
struct SettingsAvatar: View {
    let size: CGFloat
    @EnvironmentObject private var profile: ProfileStore

    var body: some View {
        Group {
            if profile.hasAvatar { ProfileAvatarView(imageData: profile.avatarImageData, size: size) }
            else { GooseSpot("person", hue: .heart, size: size) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(profile.hasAvatar ? settingsText("Your profile photo") : settingsText("No profile photo set"))
    }
}

enum SettingsMeasure {
    static func height(_ cm: Double, imperial: Bool) -> String {
        guard imperial else { return "\(String(format: "%.0f", cm)) cm" }
        let parts = UnitFormatter.cmToFeetInches(cm)
        return "\(parts.feet)′ \(parts.inches)″"
    }

    static func weight(_ kg: Double, imperial: Bool) -> String {
        imperial ? "\(String(format: "%.0f", UnitFormatter.kgToPounds(kg))) lb" : "\(String(format: "%.1f", kg)) kg"
    }
}

// MARK: Strap

/// Reads the live connection, which can change every second, so it stays apart from the rest of the page.
private struct SettingsStrapBlock: View {
    let model: AppModel
    @EnvironmentObject private var live: LiveState
    @AppStorage("selectedWhoopModel") private var selectedWhoopModelRaw = WhoopModel.whoop4.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(title).font(GooseStyle.name)
                    Spacer(minLength: NoopMetrics.space2)
                    if live.charging == true, live.batteryPct != nil { Text("Charging").font(GooseStyle.label) }
                }
                .foregroundStyle(StrandPalette.textPrimary)
                HStack(alignment: .center) {
                    GooseNumber(live.batteryPct.map { "\(Int($0.rounded()))" }, unit: "%", font: GooseStyle.heroNumber)
                    Spacer()
                    Image(systemName: batterySymbol).font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(batteryHue.strong)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(spokenBattery)

            GooseCompareBar((live.batteryPct ?? 0) / 100, color: batteryHue.strong, track: GooseStyle.trackOnHue)
            Text(live.strapStatusDetail.gooseNamed).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            SettingsButtons {
                Button("Re-scan") { model.scan() }.buttonStyle(SettingsButtonStyle())
                Button("Disconnect") { model.disconnect() }.buttonStyle(SettingsButtonStyle(tone: .white))
                    .disabled(!live.connected && !live.bonded)
            }
            NavigationLink(value: SettingsGroup.strap) {
                HStack {
                    Text(canRename ? "Strap name, log and syncing" : "Strap log and syncing").font(GooseStyle.name)
                    Spacer()
                    Image(systemName: "chevron.right").font(GooseStyle.name).accessibilityHidden(true)
                }
                .foregroundStyle(StrandPalette.textPrimary)
                .frame(minHeight: GooseStyle.minHitTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(SettingsPressStyle())
        }
        .gooseBlock(live.connectionStatusIsActive ? .charge : .warm, radius: GooseStyle.heroRadius)
    }

    private var canRename: Bool { selectedWhoopModelRaw == WhoopModel.whoop4.rawValue }

    /// The same four states as `connectionStatusLabel`, in plainer words.
    private var title: String {
        if live.connectionStatusIsActive { return settingsText("Strap connected") }
        if live.connected && live.bonded { return settingsText("Live heart rate only, not fully paired") }
        if live.connected { return settingsText("Connected, still pairing") }
        return settingsText("Strap not connected")
    }

    private var spokenBattery: String {
        guard let pct = live.batteryPct else { return settingsText("Battery not known yet") }
        let whole = Int(pct.rounded())
        return live.charging == true ? settingsText("Battery \(whole)% · Charging") : settingsText("Battery \(whole)%")
    }

    private var batteryHue: GooseHue {
        guard let pct = live.batteryPct else { return .charge }
        return pct <= 15 ? .heart : pct <= 30 ? .effort : .charge
    }

    private var batterySymbol: String {
        guard let pct = live.batteryPct else { return "battery.0percent" }
        if live.charging == true { return "battery.100percent.bolt" }
        return pct > 87 ? "battery.100percent" : pct > 62 ? "battery.75percent"
            : pct > 37 ? "battery.50percent" : pct > 12 ? "battery.25percent" : "battery.0percent"
    }
}

// MARK: Group tiles

private struct SettingsTiles: View {
    @AppStorage(AccentColor.storageKey) private var accentRaw = AccentColor.mint.rawValue
    @AppStorage(ChartStyle.storageKey) private var chartStyleRaw = ChartStyle.titanium.rawValue
    @AppStorage(SceneBackgroundPrefs.enabledKey) private var showDayCycleBackground = true
    @AppStorage(CardAppearancePrefs.opacityKey) private var cardOpacityPercent = CardAppearancePrefs.defaultPercent
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw = AppearanceMode.system.rawValue

    @AppStorage(UnitPrefs.systemKey) private var unitSystemRaw = UnitSystem.metric.rawValue
    @AppStorage(UnitPrefs.temperatureKey) private var temperatureRaw = ""
    @AppStorage(ClockFormatPreference.defaultsKey) private var clockFormatRaw = ClockFormatPreference.system.rawValue

    @AppStorage(UnitPrefs.liveActivityKey) private var liveActivityEnabled = true
    @AppStorage(UnitPrefs.liftLiveActivityKey) private var liftLiveActivityEnabled = true
    @AppStorage(UnitPrefs.syncLiveActivityKey) private var syncLiveActivityEnabled = true
    @AppStorage(PuffinExperiment.journalReminderKey) private var journalReminderEnabled = true

    @AppStorage(HydrationStore.enabledKey) private var hydrationEnabled = false
    @AppStorage(PuffinExperiment.autoDetectWorkoutsKey) private var autoDetectWorkoutsEnabled = false
    @AppStorage("workoutKeepScreenOn") private var workoutKeepScreenOn = false
    @AppStorage("noop.coachEnabled") private var coachEnabled = true
    @AppStorage(LiveSessionPrefs.betaKey) private var liveSessionsBeta = true
    @AppStorage("noop.liquidTodayEnabled") private var liquidTodayEnabled = true

    @AppStorage(UnitPrefs.effortScaleKey) private var effortScaleRaw = EffortScale.hundred.rawValue
    @AppStorage(UnitPrefs.hrvWindowKey) private var hrvWindowRaw = HrvWindow.whole.rawValue

    var body: some View {
        pair {
            SettingsTile(.look, "Look", look, symbol: "paintpalette", hue: .rest)
            SettingsTile(.units, "Units and language", units, symbol: "ruler", hue: .oxygen)
        }
        pair {
            SettingsTile(.lockScreen, "Lock Screen and reminders",
                         count([liveActivityEnabled, liftLiveActivityEnabled, syncLiveActivityEnabled, journalReminderEnabled]),
                         symbol: "lock.iphone", hue: .warm)
            SettingsTile(.extras, "Extras",
                         count([hydrationEnabled, autoDetectWorkoutsEnabled, workoutKeepScreenOn, coachEnabled,
                                liveSessionsBeta, liquidTodayEnabled]),
                         symbol: "sparkle", hue: .effort)
        }
        pair {
            SettingsTile(.scores, "Scores and HRV", scores, symbol: "waveform.path.ecg", hue: .breath)
            SettingsTile(.backup, "Backup and data", settingsText("Export, import, storage"),
                         symbol: "externaldrive", hue: .plain)
        }
    }

    private func pair<Tiles: View>(@ViewBuilder _ tiles: () -> Tiles) -> some View {
        HStack(spacing: 10) { tiles() }.fixedSize(horizontal: false, vertical: true)
    }

    private func count(_ switches: [Bool]) -> String {
        String(localized: "\(switches.filter { $0 }.count) of \(switches.count) on")
    }

    private var look: String {
        let preset = ThemePreset.matching(accent: .resolve(accentRaw), chart: .resolve(chartStyleRaw),
                                          backdrop: showDayCycleBackground, cardOpacity: cardOpacityPercent)
        switch AppearanceMode.resolve(appearanceRaw) {
        case .system: return String(localized: "\(preset.label) preset, theme follows your iPhone")
        case .light:  return String(localized: "\(preset.label) preset, light theme")
        case .dark:   return String(localized: "\(preset.label) preset, dark theme")
        }
    }

    private var units: String {
        let body = UnitSystem(rawValue: unitSystemRaw) ?? .metric
        let temperature = TemperatureUnit(rawValue: temperatureRaw) ?? body.temperatureMatching
        let twentyFour = ClockFormat.uses24Hour(preference: .from(stored: clockFormatRaw),
                                                systemUses24Hour: AppClock.systemUses24Hour)
        return [body == .imperial ? settingsText("Imperial") : settingsText("Metric"),
                temperature == .fahrenheit ? "°F" : "°C",
                twentyFour ? settingsText("24-hour clock") : settingsText("12-hour clock")].joined(separator: ", ")
    }

    private var scores: String {
        [effortScaleRaw == EffortScale.whoop.rawValue ? settingsText("Effort 0 to 21") : settingsText("Effort 0 to 100"),
         hrvWindowRaw == HrvWindow.deep.rawValue ? settingsText("HRV in deep sleep") : settingsText("HRV all night")]
            .joined(separator: ", ")
    }
}

private struct SettingsTile: View {
    let group: SettingsGroup
    let title: LocalizedStringKey
    let note: String
    let symbol: String
    let hue: GooseHue

    init(_ group: SettingsGroup, _ title: LocalizedStringKey, _ note: String, symbol: String, hue: GooseHue) {
        self.group = group; self.title = title; self.note = note; self.symbol = symbol; self.hue = hue
    }

    var body: some View {
        NavigationLink(value: group) {
            VStack(alignment: .leading, spacing: 3) {
                if hue == .plain {
                    // The grey tile is the same grey as `.plain`'s solid spot in dark mode.
                    Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(StrandPalette.surfaceRaised)
                        .frame(width: 44, height: 44)
                        .background(StrandPalette.textPrimary, in: Circle())
                } else {
                    GooseSpot(symbol, hue: hue, size: 44)
                }
                Spacer(minLength: NoopMetrics.space3)
                Text(title).font(.system(.headline, weight: .heavy)).foregroundStyle(StrandPalette.textPrimary)
                Text(note).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .padding(NoopMetrics.space4)
            .frame(maxWidth: .infinity, minHeight: 166, maxHeight: .infinity, alignment: .topLeading)
            .background(hue == .plain ? GooseStyle.track : hue.pale,
                        in: RoundedRectangle(cornerRadius: GooseStyle.blockRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: GooseStyle.blockRadius, style: .continuous))
        }
        .buttonStyle(LiquidPressStyle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: Streak

/// Days in a row with a Charge score (#569).
private struct SettingsStreak: View {
    @ObservedObject var repo: Repository

    var body: some View {
        let today = AnalyticsEngine.dayString(Int(Date().timeIntervalSince1970),
                                              offsetSec: TimeZone.current.secondsFromGMT())
        let streak = StreakCalculator.streaks(dayKeys: repo.days.map(\.day),
                                              qualified: repo.days.map { $0.recovery != nil }, today: today)
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Streak").font(GooseStyle.name)
                number(streak.current, streak.current == 1 ? settingsText("day in a row") : settingsText("days in a row"),
                       font: GooseStyle.blockNumber, unit: GooseStyle.cardTitle)
            }
            Spacer(minLength: NoopMetrics.space3)
            VStack(alignment: .trailing, spacing: 0) {
                Text("Longest").font(GooseStyle.body).foregroundStyle(GooseStyle.onSceneSoft)
                number(streak.longest, streak.longest == 1 ? settingsText("day") : settingsText("days"),
                       font: GooseStyle.tileNumber, unit: GooseStyle.unit)
            }
        }
        .foregroundStyle(GooseStyle.onScene)
        .padding(.horizontal, GooseStyle.blockPadding)
        .padding(.vertical, NoopMetrics.space4)
        .background(GooseStyle.scene(.steady).sky,
                    in: RoundedRectangle(cornerRadius: GooseStyle.blockRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func number(_ value: Int, _ word: String, font: Font, unit: Font) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(verbatim: "\(value)").font(font).monospacedDigit()
            Text(word).font(unit)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

// MARK: About

private struct SettingsAbout: View {
    @StateObject private var updates = UpdateChecker()
    @AppStorage(UpdateWatch.Keys.enabled) private var autoCheckUpdates = UpdateAvailability.defaultEnabled
    @Environment(\.openURL) private var openURL
    @State private var showWhatsNew = false

    var body: some View {
        GooseSectionTitle("About", note: String(localized: "Version \(UpdateWatch.installedVersion)"))
        SettingsExpiry()
        SettingsRows {
            SettingsSwitch(title: settingsText("Check automatically"),
                           note: settingsText("Once a day, NOOP asks GitHub for the latest version number and puts a note in Updates if there's a newer one. Nothing about you is sent, and it never installs anything."),
                           isOn: $autoCheckUpdates)
            check
            if case .available(let version, let url, let notes) = updates.state { available(version, url, notes) }
            Link(destination: URL(string: "https://github.com/ryanbr/noop")!) {
                SettingsGoRow(title: settingsText("Project home and source"),
                              note: settingsText("GitHub: code, releases, issues and the wiki."),
                              symbol: "link", trailing: "arrow.up.right")
            }
            .buttonStyle(SettingsPressStyle())
            .accessibilityLabel("Project home and source code on GitHub")
        }
        .sheet(isPresented: $showWhatsNew) { WhatsNewView(onClose: { showWhatsNew = false }) }
        words
    }

    private var check: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            SettingsButtons {
                Button { updates.check(currentVersion: UpdateWatch.installedVersion) } label: {
                    if updates.state == .checking {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small).tint(StrandPalette.surfaceRaised)
                            Text("Checking…")
                        }
                    } else {
                        Text("Check for updates")
                    }
                }
                .buttonStyle(SettingsButtonStyle())
                .disabled(updates.state == .checking)
                Button("What's new") { showWhatsNew = true }.buttonStyle(SettingsButtonStyle(tone: .grey))
            }
            if case .upToDate(let version) = updates.state {
                Text("You're on the latest (\(version)).").font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
            } else if case .failed = updates.state {
                Text("Couldn't check. Try again.").font(GooseStyle.label).foregroundStyle(StrandPalette.statusWarning)
            }
            SettingsBody(settingsText("Checks the project's home (GitHub) for the latest version when you tap. Nothing else is sent."))
        }
        .settingsRow()
    }

    private func available(_ version: String, _ url: URL, _ notes: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Version \(version) is available").font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
            if !notes.isEmpty {
                ScrollView {
                    SettingsBody(notes)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .frame(maxHeight: 150)
            }
            Button("Download") { openURL(url) }.buttonStyle(SettingsButtonStyle())
        }
        .settingsRow(.warm)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(settingsText("NOOP is not a medical device. It is for informational and personal-insight purposes only and is not intended to diagnose, treat, cure or prevent any condition. Talk to a clinician for medical advice."))
                .font(GooseStyle.body).foregroundStyle(StrandPalette.textPrimary)
            Text(settingsText("A standalone companion for your WHOOP. Everything stays on this device: your history, your live stream, your numbers. Nothing is uploaded. NOOP is an independent, experimental project, not the WHOOP app."))
                .font(GooseStyle.caption).foregroundStyle(StrandPalette.textPrimary)
            Text("Built on johnmiddleton12/my-whoop (WHOOP 4.0 protocol) and b-nnett/goose (WHOOP 5.0 protocol). Open-source BLE reverse-engineering work. Thank you.")
                .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .gooseBlock()
    }
}

/// When this sideloaded build stops opening. Draws nothing for a build that carries no expiry.
struct SettingsExpiry: View {
    @State private var days = IOSDiagnostics.capture().expiryDaysRemaining()

    var body: some View {
        if let days {
            SettingsWarning(title: title(days), text: detail(days),
                            symbol: days <= 3 ? "exclamationmark.triangle.fill" : "clock",
                            hue: days <= 3 ? .effort : days <= 7 ? .warm : .plain)
        }
    }

    private func title(_ days: Int) -> String {
        if days < 0 { return String(localized: "Expired") }
        if days == 0 { return String(localized: "Expires today") }
        return days == 1 ? String(localized: "Expires in 1 day") : String(localized: "Expires in \(days) days")
    }

    private func detail(_ days: Int) -> String {
        if days < 0 {
            return days == -1
                ? String(localized: "This sideloaded build expired 1 day ago. Re-sign it to keep it running.")
                : String(localized: "This sideloaded build expired \(-days) days ago. Re-sign it to keep it running.")
        }
        if days == 0 { return String(localized: "This sideloaded build expires today. Re-sign to keep it running.") }
        return days == 1
            ? String(localized: "This sideloaded build expires in 1 day. Re-sign to keep it running.")
            : String(localized: "This sideloaded build expires in \(days) days. Re-sign to keep it running.")
    }
}
