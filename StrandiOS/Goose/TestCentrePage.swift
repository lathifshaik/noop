import SwiftUI
import StrandDesign
import StrandAnalytics
import StrandImport
import WhoopStore

// MARK: - Test Centre: the tests, the bug report and the everyday tools

extension TestCentreScreen {

    static func activeTests() -> Set<TestDomain> {
        Set(TestModeRegistry.all.map(\.domain).filter { TestCentre.active($0) })
    }

    var testsPage: some View {
        let modes = TestCentreLayout.visibleModes(is5MG: is5MG)
        let running = modes.filter { runningTests.contains($0.domain) }
        let idle = modes.filter { !runningTests.contains($0.domain) }
        return ScreenScaffold(title: "Test Centre") {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                reportCard
                lastReport
                if !running.isEmpty {
                    GooseSectionTitle("Running now", note: String(localized: "\(running.count) of \(modes.count) on"))
                    ForEach(running) { mode in
                        TestCentreRunningTest(mode: mode, live: live, isOn: testBinding(mode)) { share(mode) }
                    }
                }
                if !idle.isEmpty {
                    GooseSectionTitle("Turn on a test")
                    TestCentreNote(Text("Each test logs extra detail for one part of the app while you wear the strap, then bundles it for a bug report."))
                    TestCentreGroup {
                        ForEach(idle) { mode in
                            TestCentreIdleTest(mode: mode, isOn: testBinding(mode)) { share(mode) }
                        }
                    }
                    TestCentreNote(Text("While a test is on it shows its own live readings here."))
                }
                GooseSectionTitle("Tools")
                everydayTools
            }
        }
        .onAppear {
            runningTests = Self.activeTests()
            ScheduledDebugExport.activateIfEnabled()
            // The frame monitor may only run while this page is showing and its test is on.
            if runningTests.contains(.display) { Self.startDisplayMonitor(live: live, model: model) }
        }
        .onDisappear { DisplayPerformanceMonitor.shared.stop() }
        .sheet(item: $report.pending) { _ in TestCentreReviewSheet(report: report) }
        .confirmationDialog("Recalibrate your Charge baseline?",
                            isPresented: $showRecalibrateConfirm, titleVisibility: .visible) {
            Button("Recalibrate") { recalibrateCharge() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This restarts the roughly 4-night build-up for Charge and your HRV baseline. Your history stays.")
        }
        .alert(infoTitle, isPresented: $showInfo) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(infoMessage)
        }
    }

    // MARK: Tests

    private func testBinding(_ mode: TestMode) -> Binding<Bool> {
        Binding(get: { runningTests.contains(mode.domain) }, set: { setTest(mode, $0) })
    }

    private func setTest(_ mode: TestMode, _ isOn: Bool) {
        if isOn { TestCentre.activate(mode.domain) } else { TestCentre.deactivate(mode.domain) }
        if mode.domain == .display {
            if isOn { Self.startDisplayMonitor(live: live, model: model) } else { DisplayPerformanceMonitor.shared.stop() }
        }
        withAnimation(.easeOut(duration: 0.25)) {
            if isOn { runningTests.insert(mode.domain) } else { runningTests.remove(mode.domain) }
        }
    }

    private func share(_ mode: TestMode) { report.start(mode: mode, live: live, repo: model.repo) }

    // MARK: Report

    private var reportCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text("Something wrong?").font(GooseStyle.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength: NoopMetrics.space2)
                Image(systemName: "ladybug").font(.system(size: 28, weight: .semibold)).accessibilityHidden(true)
            }
            Text("Goose builds a redacted .zip, shows you exactly what is in it, then opens a prefilled GitHub issue. You attach the file next.")
                .font(GooseStyle.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6).padding(.bottom, 14)
            Button("Report a bug with my log") { share(Self.masterReportMode) }
                .buttonStyle(TestCentreReportPill())
        }
        .foregroundStyle(StrandPalette.surfaceRaised)
        .padding(GooseStyle.blockPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(StrandPalette.textPrimary, in: RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }

    /// What the last share did, and the paste-in copy for anyone who cannot attach the .zip.
    @ViewBuilder var lastReport: some View {
        if report.lastStatus != nil || report.copyableReport != nil {
            TestCentreSplit(spacing: NoopMetrics.space3) {
                TestCentreWords("Last report", report.lastStatus.map { Text(verbatim: $0) }
                                ?? Text("Ready to paste into the GitHub issue."))
                if let text = report.copyableReport {
                    TestCentreCopy(title: "Copy report.txt") { PlatformPasteboard.copy(text) }
                        .accessibilityLabel("Copy the redacted report to the clipboard")
                }
            }
            .gooseBlock(padding: NoopMetrics.space4)
        }
    }

    // MARK: Tools

    private var everydayTools: some View {
        TestCentreGroup {
            TestCentreSplit(spacing: 6) {
                TestCentreWords("Strap log", Text("Grab this when you report a bug. It tells me what the app saw."))
                HStack(spacing: 6) {
                    TestCentreCopy(title: "Copy") { PlatformPasteboard.copy(live.exportableLogText()) }
                        .accessibilityLabel("Copy the strap log")
                    Button("Save") { saveStrapLog() }
                        .buttonStyle(TestCentrePill(fill: .onWhite))
                        .accessibilityLabel("Save the strap log")
                }
            }
            .testCentreRow()

            Button { showRecalibrateConfirm = true } label: {
                TestCentreRowLabel("arrow.uturn.backward", "Recalibrate Charge baseline",
                                   Text("Restarts the roughly 4-night build-up. No stored day is deleted."))
            }
            .buttonStyle(LiquidPressStyle())

            Button { runSkinTempBackfill() } label: {
                TestCentreRowLabel("thermometer.medium", "Fill in missing skin temperatures",
                                   Text("For nights older than the 21-night scoring window, worked out the same way as scoring. Never overwrites a measured value. The result also goes in the strap log.")) {
                    if skinTempBackfillRunning { ProgressView() } else { TestCentreChevron() }
                }
            }
            .buttonStyle(LiquidPressStyle())
            .disabled(skinTempBackfillRunning)
            if let status = skinTempBackfillStatus {
                Text(verbatim: status).font(GooseStyle.caption).foregroundStyle(StrandPalette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .testCentreRow(.warm)
            }

            TestCentreDumpRow { PlatformPasteboard.copy(live.exportableLogText()) }

            NavigationLink {
                TestCentreScreen(model: model, page: .tools, report: report)
            } label: {
                TestCentreRowLabel("gearshape", "More tools",
                                   Text("Daily export, WHOOP 5/MG, Oura, Polar and test algorithms."))
            }
            .buttonStyle(LiquidPressStyle())
        }
    }

    private func saveStrapLog() {
        Task {
            let extra = await DebugDataDiagnostics.dynamicLines(repo: model.repo)
            FileExport.exportText(live.exportableLogText(extraHeaderLines: extra),
                                  suggestedName: FileExport.timestampedName("noop-strap-log", ext: "txt"))
        }
    }
}

private struct TestCentreDumpRow: View {
    let copy: () -> Void
    @State private var copied = 0

    var body: some View {
        Button { copy(); copied += 1 } label: {
            TestCentreRowLabel("list.bullet", "Copy environment dump") {
                if copied > 0 {
                    Text("Copied").font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
                } else {
                    TestCentreChevron()
                }
            }
        }
        .buttonStyle(LiquidPressStyle())
        .task(id: copied) {
            guard copied > 0 else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { copied = 0 }
        }
    }
}

/// White on the dark card, and the reverse at night.
private struct TestCentreReportPill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(.callout, weight: .bold))
            .foregroundStyle(StrandPalette.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(StrandPalette.surfaceRaised, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Capsule())
    }
}

// MARK: - One test

/// How a test looks on the iPhone. A test this does not know shows the registry's own words.
private struct TestCentreLook {
    let title: String
    let blurb: String
    let symbol: String
    let hue: GooseHue

    init(_ mode: TestMode) {
        switch mode.domain {
        case .sleep:
            title = String(localized: "Sleep and Rest"); symbol = "moon"; hue = .rest
            blurb = String(localized: "Wear it a few nights so we can see what kept or dropped each sleep.")
        case .connection:
            title = String(localized: "Connection and Sync"); symbol = "link"; hue = .charge
            blurb = String(localized: "For a strap that keeps dropping or won't finish a sync.")
        case .workouts:
            title = String(localized: "Workouts and GPS"); symbol = "figure.run"; hue = .effort
            blurb = String(localized: "A workout went missing or auto-detect didn't fire.")
        case .display:
            title = String(localized: "Display and Performance"); symbol = "paintpalette"; hue = .breath
            blurb = String(localized: "A screen looks wrong or feels laggy. Grab a screenshot too.")
        case .dataImport:
            title = String(localized: "Import and Data"); symbol = "square.and.arrow.down"; hue = .oxygen
            blurb = String(localized: "A file import dropped rows or came in wrong.")
        case .steps:
            title = String(localized: "Steps"); symbol = "figure.walk"; hue = .effort
            blurb = String(localized: "Your steps look off next to your phone.")
        case .battery:
            title = String(localized: "Battery and Charging"); symbol = "battery.50"; hue = .warm
            blurb = String(localized: "Wear it a few days to fit your real battery drain.")
        case .recovery:
            title = String(localized: "Recovery (Charge)"); symbol = "heart"; hue = .heart
            blurb = String(localized: "Charge looks wrong. See what moved it.")
        case .hrv:
            title = String(localized: "HRV"); symbol = "waveform.path.ecg"; hue = .charge
            blurb = String(localized: "HRV is missing or looks off.")
        default:
            title = mode.title; blurb = mode.blurb; symbol = mode.icon; hue = .oxygen
        }
    }
}

private struct TestCentreIdleTest: View {
    let mode: TestMode
    @Binding var isOn: Bool
    let share: () -> Void

    var body: some View {
        let look = TestCentreLook(mode)
        HStack(spacing: NoopMetrics.space3) {
            TestCentreIcon(symbol: look.symbol, hue: .plain)
            TestCentreWords("\(look.title)", Text(verbatim: look.blurb))
            VStack(spacing: 0) {
                Toggle("", isOn: $isOn).labelsHidden().tint(GooseHue.charge.solid)
                    .frame(minHeight: GooseStyle.minHitTarget)
                    .accessibilityLabel("\(look.title) test mode")
                Button("Share", action: share)
                    .buttonStyle(.plain)
                    .font(GooseStyle.button).foregroundStyle(StrandPalette.textPrimary)
                    .frame(minWidth: 60, minHeight: GooseStyle.minHitTarget)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Share \(look.title)")
            }
        }
        .testCentreRow()
    }
}

private struct TestCentreRunningTest: View {
    let mode: TestMode
    @ObservedObject var live: LiveState
    @Binding var isOn: Bool
    let share: () -> Void
    /// Days this test itself left a trace on. Reading it means reading the whole log, so it is worked out
    /// when the log changes rather than on every heartbeat.
    @State private var captured: Int?

    var body: some View {
        let look = TestCentreLook(mode)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: NoopMetrics.space3) {
                TestCentreIcon(symbol: look.symbol, hue: look.hue)
                TestCentreWords("\(look.title)", Text(verbatim: status))
                Toggle("", isOn: $isOn).labelsHidden().tint(GooseHue.charge.solid)
                    .frame(minHeight: GooseStyle.minHitTarget)
                    .accessibilityLabel("\(look.title) test mode")
            }
            if case let .guided(_, target) = mode.capture, let captured {
                HStack(spacing: 6) {
                    ForEach(0..<target, id: \.self) { i in
                        Capsule().fill(i < captured ? look.hue.strong : GooseStyle.trackOnHue).frame(height: 22)
                    }
                }
                .padding(.top, NoopMetrics.space3)
                .accessibilityHidden(true)
            }
            Text(verbatim: look.blurb).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 10)
            TestCentreReadout(domain: mode.domain, live: live)
            Button("Share this test", action: share)
                .buttonStyle(TestCentrePill(wide: true))
                .accessibilityLabel("Share \(look.title)")
                .padding(.top, 10)
        }
        .gooseBlock(look.hue, radius: GooseStyle.heroRadius, padding: NoopMetrics.space4)
        .onAppear(perform: recount)
        .onChange(of: live.logRevision) { _, _ in recount() }
    }

    private var status: String {
        if case .guided = mode.capture, captured == nil { return String(localized: "On") }
        return TestCentreLayout.statusText(for: mode, active: true, elapsedSeconds: nil, capturedUnits: captured)
    }

    private func recount() {
        guard case .guided = mode.capture else { return }
        captured = CaptureAccumulator.capturedDays(domain: mode.domain, reportText: live.exportableLogText(),
                                                   tzOffsetSeconds: TimeZone.current.secondsFromGMT())
    }
}

/// A test's own live readings, from the same resolvers the Mac panels use.
private struct TestCentreReadout: View {
    let domain: TestDomain
    @ObservedObject var live: LiveState

    private struct Line: Identifiable {
        let name: String
        let value: String
        var id: String { name }
        init(_ name: String, _ value: String) { self.name = name; self.value = value }
    }

    var body: some View {
        let lines = lines
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(lines.enumerated()), id: \.element.id) { i, line in
                    if i > 0 { Rectangle().fill(GooseStyle.track).frame(height: 1) }
                    // A long value goes under its name rather than being cut.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: NoopMetrics.space3) { name(line); Spacer(minLength: 0); value(line) }
                        VStack(alignment: .leading, spacing: 2) {
                            name(line)
                            value(line).fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 8)
                    .accessibilityElement(children: .combine)
                }
                if let warning {
                    Text(verbatim: warning).font(GooseStyle.caption).foregroundStyle(StrandPalette.statusWarning)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 2)
            .background(GooseStyle.trackOnHue, in: RoundedRectangle(cornerRadius: GooseStyle.factRadius, style: .continuous))
        }
    }

    private func name(_ line: Line) -> some View {
        Text(verbatim: line.name).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
    }

    private func value(_ line: Line) -> some View {
        Text(verbatim: line.value).font(GooseStyle.button).monospacedDigit().foregroundStyle(StrandPalette.textPrimary)
    }

    /// The strap clock reading 1970/71 is the commonest reason for no history, so it is said in words.
    private var warning: String? {
        guard domain == .connection else { return nil }
        return ConnectionReadout.rtcWarning(deviceClockUnix: ConnectionReadout.clockCorrelatedDevice(logLines: live.log),
                                            strapNewestUnix: live.strapRange?.newestUnix,
                                            batteryPct: live.batterySamples.last?.soc)
    }

    private var lines: [Line] {
        let tail = live.taggedTail(domain: domain)
        switch domain {
        case .sleep:
            let density = SleepReadout.hrDensityPerMinute(hr: live.recentHrSamples)
            let motion = SleepReadout.gravityCoverageFraction(gravity: live.recentGravitySamples, hr: live.recentHrSamples)
            return [Line(String(localized: "Heart rate samples a minute"),
                         live.recentHrSamples.isEmpty ? String(localized: "no live HR yet") : String(format: "%.1f", density)),
                    Line(String(localized: "Motion coverage"),
                         live.recentGravitySamples.isEmpty ? String(localized: "no live motion yet")
                                                           : String(format: "%.0f%%", motion * 100)),
                    Line(String(localized: "Last check that fired"),
                         SleepReadout.lastGateFired(taggedTail: tail) ?? String(localized: "no night yet"))]
        case .battery:
            return [Line(String(localized: "Current charge"), live.batteryReadout("currentSoc")),
                    Line(String(localized: "Estimated runtime left"), live.batteryReadout("estimateDaysLeft")),
                    Line(String(localized: "Slope source"), live.batteryReadout("slopeSource"))]
        case .connection:
            let now = Int(Date().timeIntervalSince1970)
            return [Line(String(localized: "Connected for"),
                         live.connected ? ConnectionReadout.uptimeLabel(taggedTail: tail, nowUnix: now)
                                        : String(localized: "not connected")),
                    Line(String(localized: "Reconnects this run"), String(ConnectionReadout.reconnectCount(taggedTail: tail))),
                    Line(String(localized: "Last sync result"),
                         ConnectionReadout.lastOffloadResult(taggedTail: tail) ?? String(localized: "no sync yet")),
                    Line(String(localized: "Rows pulled, session"),
                         ConnectionReadout.sessionRows(taggedTail: tail)?.formatted() ?? String(localized: "no sync yet")),
                    Line(String(localized: "Rows pulled, all time"), TestCentre.cumulativeDrainedRows().formatted()),
                    Line(String(localized: "Clock set"),
                         ConnectionReadout.clockLatchedLabel(
                            deviceClockUnix: ConnectionReadout.clockCorrelatedDevice(logLines: live.log),
                            strapNewestUnix: live.strapRange?.newestUnix)),
                    Line(String(localized: "Last frame"),
                         ConnectionReadout.lastFrameLabel(lastFrameUnix: live.lastFrameAtUnix, nowUnix: now))]
        case .recovery:
            return [Line(String(localized: "Last Charge breakdown"),
                         TestReadout.lastChargeBreakdown(taggedTail: tail) ?? String(localized: "no night scored yet"))]
        case .hrv:
            return [Line(String(localized: "Last HRV reading"),
                         TestReadout.lastHrvComputation(taggedTail: tail) ?? String(localized: "no reading yet"))]
        case .steps:
            return [Line(String(localized: "Steps today"),
                         StepsReadout.stepsToday(taggedTail: tail)?.formatted() ?? String(localized: "no estimate yet")),
                    Line(String(localized: "Calibration"),
                         StepsReadout.calibrationState(taggedTail: tail) ?? String(localized: "no calibration yet"))]
        case .workouts:
            return [Line(String(localized: "Last session"),
                         WorkoutsReadout.lastSessionSummary(taggedTail: tail) ?? String(localized: "no session yet"))]
        case .dataImport:
            return [Line(String(localized: "Last import"),
                         ImportReadout.lastImportSummary(taggedTail: tail) ?? String(localized: "no import yet"))]
        case .display:
            return [Line(String(localized: "Device metrics"),
                         DisplayReadout.deviceMetricsNow(taggedTail: tail) ?? String(localized: "reading…")),
                    Line(String(localized: "Frame summary"),
                         DisplayReadout.frameSummaryNow(taggedTail: tail) ?? String(localized: "no window yet"))]
        default:
            return []
        }
    }
}

// MARK: - Review before sharing

/// The exact redacted report, before anything leaves the phone. Only Share sends it on.
struct TestCentreReviewSheet: View {
    @ObservedObject var report: TestCentreReport
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let preview = report.pending?.gate.previewText ?? ""
        ScreenScaffold(title: "Review before sharing") {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                Text("This is exactly what your report will contain. Nothing leaves \(Platform.deviceNounPhrase) until you tap Share.")
                    .font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if report.pending?.modeInactive == true {
                    Text("Heads up: this test mode is off, so the report has no capture for it. For a useful report, turn the mode on, reproduce the problem while wearing the strap, then report again.")
                        .font(GooseStyle.body).foregroundStyle(StrandPalette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .gooseBlock(.warm, padding: NoopMetrics.space4)
                }
                ScrollView {
                    Text(preview.isEmpty ? String(localized: "(nothing to share yet)") : preview)
                        .font(StrandFont.mono).foregroundStyle(StrandPalette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .frame(maxHeight: 360)
                .gooseBlock(padding: NoopMetrics.space4)
                HStack(spacing: NoopMetrics.space2) {
                    Button("Cancel") { report.cancel(); dismiss() }
                        .buttonStyle(TestCentrePill(fill: .onWhite, wide: true, height: 50))
                    Button("Share") { report.confirm(); dismiss() }
                        .buttonStyle(TestCentrePill(wide: true, height: 50))
                }
            }
        }
    }
}
