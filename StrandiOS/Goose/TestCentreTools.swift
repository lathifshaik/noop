import SwiftUI
import StrandDesign
import StrandAnalytics
import OuraProtocol
import WhoopProtocol
import WhoopStore

// MARK: - Test Centre, More tools: daily export, strap and ring experiments, test algorithms

extension TestCentreScreen {

    var toolsPage: some View {
        // Read so that coming back to this page looks again at which devices are paired.
        _ = refreshToken
        return ScreenScaffold(title: "More tools") {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                TestCentreNote(Text("For testing. None of this is needed for normal recording or syncing."))
                GooseSectionTitle("Daily export")
                dailyExport
                lastReport
                if is5MG {
                    GooseSectionTitle("WHOOP 5 and MG")
                    whoopSwitches
                    whoopWrites
                }
                if ouraPaired {
                    GooseSectionTitle("Oura ring")
                    ouraSwitches
                    ouraDetailWrite
                    ouraFeatures
                }
                if let polarIdentity {
                    GooseSectionTitle("Polar strap")
                    TestCentreGroup {
                        TestCentreSwitch("Polar debug logging",
                                         Text("\(polarIdentity). Logs this to the strap log on each connect, so a Polar bug report shows the model Goose resolved your strap to."),
                                         isOn: $polarDebugLogging)
                            .testCentreRow(polarDebugLogging ? .heart : .plain)
                    }
                }
                GooseSectionTitle("Test algorithms")
                hrvReadiness
                TestCentreGroup {
                    TestCentreSwitch("Finer heart rate gap-fill",
                                     Text("WHOOP 5/MG only. Finer steps when Goose works heart rate out from the strap's optical signal. Only fills seconds the strap never reported. Never overrides a stored heart rate."),
                                     isOn: $ppgHrSubLagInterpEnabled)
                        .testCentreRow(ppgHrSubLagInterpEnabled ? .charge : .plain)
                }
                TestCentreNote(Text("Research-grade alternatives. Opt-in, off by default, non-clinical."))
            }
        }
        .onAppear { refreshToken &+= 1 }
        .confirmationDialog("Clear scheduled exports?",
                            isPresented: $showClearExportsConfirm, titleVisibility: .visible) {
            Button("Clear", role: .destructive) { clearScheduledExports() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This deletes every scheduled strap-log and raw-capture file Goose has saved. This can't be undone.")
        }
        .alert(infoTitle, isPresented: $showInfo) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(infoMessage)
        }
    }

    // MARK: Daily export

    private var dailyExport: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            TestCentreSwitch("Export the strap log every day", isOn: $debugExportOn)
                .onChangeCompat(of: debugExportOn) { on in ScheduledDebugExport.setEnabled(on) }
            if debugExportOn {
                TestCentreSplit {
                    Text(debugExportTimeBinding.wrappedValue, format: .dateTime.hour().minute())
                        .font(GooseStyle.blockNumber).monospacedDigit()
                        .foregroundStyle(StrandPalette.textPrimary)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(changingExportTime ? "Done" : "Change time") {
                        withAnimation(.easeOut(duration: 0.2)) { changingExportTime.toggle() }
                    }
                    .buttonStyle(TestCentrePill(fill: .onHue))
                }
                if changingExportTime {
                    DatePicker("Daily auto-export time", selection: debugExportTimeBinding, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel).labelsHidden()
                        .frame(maxWidth: .infinity)
                }
                Text("Keep the last").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                TestCentreChoice(label: "Keep last exports",
                                 options: ScheduledDebugExport.keepOptions.map { ($0, "\($0)") },
                                 selection: $debugExportKeep)
                    .onChangeCompat(of: debugExportKeep) { n in ScheduledDebugExport.keepCount = n }
                Text("Older ones are removed first. On iPhone this is best-effort, because iOS decides when background tasks run. Everything stays on \(Platform.deviceNounPhrase).")
                    .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            TestCentreSplit {
                if debugExportOn {
                    Button("Run now") { runScheduledExportNow() }.buttonStyle(TestCentrePill(wide: true))
                }
                // Stays while the switch is off: files saved earlier outlive it.
                Button("Clear exports") { showClearExportsConfirm = true }
                    .buttonStyle(TestCentrePill(fill: debugExportOn ? .onHue : .onWhite, wide: true))
            }
        }
        .gooseBlock(debugExportOn ? .oxygen : .plain, radius: GooseStyle.heroRadius, padding: NoopMetrics.space4)
    }

    // MARK: WHOOP 5 and MG

    private var whoopSwitches: some View {
        TestCentreGroup {
            NavigationLink { RawDataCollectorView() } label: {
                TestCentreWatching(live) {
                    TestCentreRowLabel("waveform.path.ecg", "Raw data collector",
                                       Text("Record, review, export and delete 100 Hz motion sessions. Normal sync is unchanged.")
                                       + Text(verbatim: "\n")
                                       + (live.connected ? Text("WHOOP 5/MG connected.")
                                                         : Text("Connect your WHOOP 5/MG to start a raw-data session.")).bold(),
                                       hue: .charge)
                }
            }
            .buttonStyle(LiquidPressStyle())
            TestCentreSwitch("Protocol probes",
                             Text("Sends experimental queries and records replies in the strap log. Also turns on the experimental strap alarm."),
                             isOn: $puffinExperiments)
                .testCentreRow(puffinExperiments ? .charge : .plain)
            TestCentreSwitch("Broadcast heart rate",
                             Text("Writes a reversible setting on the strap, for Garmin, Zwift and compatible gym equipment."),
                             isOn: $broadcastHrEnabled)
                .onChangeCompat(of: broadcastHrEnabled) { model.ble.setBroadcastHr($0) }
                .testCentreRow(broadcastHrEnabled ? .charge : .plain)
            TestCentreSwitch("Passive protocol trace",
                             Text("Records frames that already arrive. It does not start sensors and can create large files. Use Daily export above to save the trace with its strap log."),
                             isOn: $puffinCapture)
                .testCentreRow(puffinCapture ? .charge : .plain)
        }
    }

    /// The two experiments that write to the strap. Each button appears, and can be pressed, only under
    /// the conditions the Mac card uses.
    private var whoopWrites: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            TestCentreSwitch("Legacy R22 flags",
                             Text("The strap accepts these, but Goose has not seen them start a separate live stream. This is not the raw data collector."),
                             isOn: $deepDataEnabled)
            TestCentreWatching(live) {
                VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                    TestCentreSplit {
                        if deepDataEnabled {
                            Button("Send sequence") { model.ble.enableWhoop5DeepData() }
                                .buttonStyle(TestCentrePill(fill: .onWhite, wide: true))
                                .disabled(!live.encryptedBond || !live.worn)
                                .accessibilityLabel("Send legacy R22 enable sequence")
                        }
                        Button("Clear on strap") { model.ble.disableWhoop5DeepData() }
                            .buttonStyle(TestCentrePill(fill: .onWhite, wide: true))
                            .disabled(!live.encryptedBond || live.r22DisableReport == BLEManager.deviceConfigProbeWaiting)
                            .accessibilityLabel("Clear legacy R22 flags on strap")
                    }
                    if let result = live.r22DisableReport {
                        writeResult(result == BLEManager.deviceConfigProbeWaiting
                                    ? String(localized: "Waiting for the strap to answer.") : result)
                    }
                }
            }
            Rectangle().fill(GooseStyle.track).frame(height: 1).padding(.vertical, 4)
            TestCentreSwitch("MG ECG raw data", Text("MG only. Protocol testing, not a medical ECG feature."),
                             isOn: $ecgRawDataEnabled)
            if ecgRawDataEnabled {
                TestCentreWatching(live) {
                    VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                        TestCentreSplit {
                            Button("Gate on") { model.ble.setEcgRawDataGate(true) }
                                .buttonStyle(TestCentrePill(fill: .onWhite, wide: true))
                            Button("Gate off") { model.ble.setEcgRawDataGate(false) }
                                .buttonStyle(TestCentrePill(fill: .onWhite, wide: true))
                        }
                        .disabled(!live.encryptedBond || live.whoop5Variant != Whoop5Variant.mg.label)
                        if let result = live.ecgRawDataGate { writeResult(result.summary) }
                    }
                }
            }
        }
        .gooseBlock(padding: NoopMetrics.space4)
    }

    private func writeResult(_ text: String) -> some View {
        Text(verbatim: text).font(GooseStyle.caption).foregroundStyle(StrandPalette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Oura

    private var ouraSwitches: some View {
        TestCentreGroup {
            TestCentreSwitch("Match nights by when they start",
                             Text("Experimental, off by default. Files each ring night under its start time, to avoid saving the same night twice. The strap log marks these lines \u{201C}onset-key(#1284)\u{201D}."),
                             isOn: $ouraOnsetKeying)
                .testCentreRow(ouraOnsetKeying ? .rest : .plain)
            TestCentreSwitch("Faster notifications",
                             Text("Experimental, off by default, and it may not be faster. Sends the official app's setting (ff, not 3f) from the next connect. The next connect after you turn it off is back on 3f. The strap log shows \u{201C}-> notify_all(ff)\u{201D}."),
                             isOn: $ouraNotifyMaskFull)
                .testCentreRow(ouraNotifyMaskFull ? .rest : .plain)
        }
    }

    private var ouraDetailWrite: some View {
        VStack(alignment: .leading, spacing: 10) {
            TestCentreWords("Write a detail to the ring",
                            Text("Experimental. Whether the ring uses it is unknown. This changes a setting on the ring itself."))
            TestCentreChoice(label: "Field", options: [(.height, String(localized: "Height")),
                                                       (.gender, String(localized: "Sex")),
                                                       (.weight, String(localized: "Weight")),
                                                       (.dateOfBirth, String(localized: "Birth"))],
                             selection: $userInfoField)
                .onChange(of: userInfoField) { _, _ in prefillUserInfoValue() }
            TestCentreSplit(spacing: 10) {
                Group {
                    if userInfoField == .dateOfBirth {
                        TextField("18 hex chars (9 bytes)", text: $userInfoRawHex)
                    } else {
                        TextField("value", text: $userInfoValueText)
                    }
                }
                .font(GooseStyle.rowNumber).foregroundStyle(StrandPalette.textPrimary)
                .autocorrectionDisabled().textInputAutocapitalization(.never)
                .padding(.horizontal, NoopMetrics.space4)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(GooseStyle.trackOnHue, in: Capsule())
                Button("Write to ring") { showUserInfoConfirm = true }
                    .buttonStyle(TestCentrePill(height: 48))
                    .disabled(userInfoValueBytes == nil)
            }
            Text("Frame: \(userInfoFramePreview)").font(GooseStyle.caption).monospaced()
                .foregroundStyle(StrandPalette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            TestCentreSplit {
                Text("Write to ring shows these exact bytes and asks first. Write zeros asks first too.")
                    .font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Write zeros") { showUserInfoZeroConfirm = true }
                .buttonStyle(TestCentrePill(fill: .onHue))
                .alert("Write zeros to the ring?", isPresented: $showUserInfoZeroConfirm) {
                    Button("Cancel", role: .cancel) { }
                    Button("Write zeros", role: .destructive) {
                        _ = model.sourceCoordinator?.ouraSource?.writeUserInfo(
                            field: userInfoField,
                            value: [UInt8](repeating: 0, count: userInfoField.valueByteCount))
                    }
                } message: {
                    Text("Sends zeros to the ring for this field. This changes ring-side config.")
                }
            }
            TestCentreKnown(Text("Writes one 0x20 user-info field to the ring and logs what comes back. The ring reports 0x5c as firmware defaults (40 y, 75 kg, sex unset, 176 cm) even though your Oura app profile is correct, and the Oura app never writes it. Whether 0x20 lands in 0x5c is UNKNOWN, and so is the value encoding: try 175 for cm, then 1750 for mm. Age has no setter, only date-of-birth, whose 9-byte layout is unknown, so it is raw hex only. Tested only on Gen 3 so far. Gen 5 validation is open."))
        }
        .gooseBlock(.rest, padding: NoopMetrics.space4)
        .onAppear { if userInfoValueText.isEmpty { prefillUserInfoValue() } }
        .alert("Write to the ring?", isPresented: $showUserInfoConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Write", role: .destructive) {
                guard let v = userInfoValueBytes else { return }
                if model.sourceCoordinator?.ouraSource?.writeUserInfo(field: userInfoField, value: v) != true {
                    ringNotWritten()
                }
            }
        } message: {
            Text("Sends \(userInfoFramePreview) to the ring. This changes ring-side config. Restore with the firmware default (height 176, weight 75, sex 2) or write zeros.")
        }
    }

    private var ouraFeatures: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            TestCentreWatching(model) {
                TestCentreGroup {
                    featureRow("Blood oxygen", OuraCommands.featureSpO2)
                    featureRow("Real steps", OuraCommands.featureRealSteps)
                    featureRow("Exercise heart rate", OuraCommands.featureExerciseHR)
                    featureRow("Pulse sampler", OuraCommands.featureCvaPpg)
                }
            }
            TestCentreNote(Text("Experimental, and not proven on our own hardware. Goose asks before it writes, then reads the status back. Unknown means the ring has not reported it on this connection."))
            TestCentreKnown(Text("Enables or disables SpO2, real-steps, exercise HR, or the CVA PPG sampler directly via SetFeatureMode, then re-reads the feature's status. Unvalidated on Goose's own hardware (OURA_PROTOCOL.md \u{00A7}7.5): a third-party report is what these buttons exist to test. Daytime HR and resting HR are deliberately not offered here: daytime HR has its own dedicated live-HR path, and resting HR has no app-level toggle at all."))
                .padding(.horizontal, 6)
        }
        .alert("Write to the ring?", isPresented: Binding(
            get: { pendingFeatureWrite != nil },
            set: { if !$0 { pendingFeatureWrite = nil } }
        ), presenting: pendingFeatureWrite) { pending in
            Button("Cancel", role: .cancel) { }
            Button("Write", role: .destructive) {
                if model.sourceCoordinator?.ouraSource?.writeFeatureMode(feature: pending.feature, mode: pending.mode) != true {
                    ringNotWritten()
                }
            }
        } message: { pending in
            Text("Sends \(pending.framePreview) to the ring. Unvalidated on Goose's own hardware (OURA_PROTOCOL.md \u{00A7}7.5). Watch the strap log for the follow-up feature-status read.")
        }
    }

    private func featureRow(_ title: LocalizedStringKey, _ feature: UInt8) -> some View {
        let on = ouraFeatureStatusIsOn(feature)
        return TestCentreSplit(spacing: 6) {
            TestCentreWords(title, Text(verbatim: ouraFeatureStatusLabel(feature)))
            HStack(spacing: 6) {
                Button("Enable") { pendingFeatureWrite = PendingFeatureWrite(feature: feature, mode: 0x01) }
                    .accessibilityLabel(Text("Enable") + Text(verbatim: " ") + Text(title))
                Button("Disable") { pendingFeatureWrite = PendingFeatureWrite(feature: feature, mode: 0x00) }
                    .accessibilityLabel(Text("Disable") + Text(verbatim: " ") + Text(title))
            }
            .buttonStyle(TestCentrePill(fill: on ? .onHue : .onWhite))
        }
        .testCentreRow(on ? .rest : .plain)
    }

    private func ringNotWritten() {
        infoTitle = String(localized: "Not written")
        infoMessage = String(localized: "No connected Oura ring. Connect the ring, then try again.")
        showInfo = true
    }

    // MARK: HRV readiness

    private var hrvReadiness: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            TestCentreSwitch("HRV readiness",
                             Text("Plews/Altini method. Rough, early testing, not yet checked against varying real data. Shows whether your last 7 nights sit above, inside or below your normal band. It changes nothing else: Charge is the same on or off."),
                             isOn: $hrvReadinessEnabled)
            if hrvReadinessEnabled {
                TestCentreWatching(model.repo) { hrvReading }
            }
        }
        .gooseBlock(hrvReadinessEnabled ? .oxygen : .plain, radius: GooseStyle.heroRadius, padding: NoopMetrics.space4)
    }

    @ViewBuilder private var hrvReading: some View {
        if let r = HRVReadiness.evaluate(avgHrv: model.repo.days.map { $0.avgHrv }) {
            let base = Int(r.baseline7Ms.rounded()), low = Int(r.normalLowMs.rounded()), high = Int(r.normalHighMs.rounded())
            VStack(alignment: .leading, spacing: 6) {
                Text(tierName(r.tier)).font(GooseStyle.blockNumber).foregroundStyle(StrandPalette.textPrimary)
                TestCentreBand(value: r.baseline7Ms, normal: r.normalLowMs...max(r.normalLowMs, r.normalHighMs), hue: .oxygen)
                TestCentreSplit {
                    Text("Your 7 nights \(base) ms")
                    Spacer(minLength: 0)
                    Text("Normal \(low) to \(high) ms")
                }
                .font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                if r.overreachingWatch {
                    Text("Overreaching watch").font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                }
            }
            .accessibilityElement(children: .combine)
        } else {
            Text("Calibrating (\(hrvValidNightCount)/\(HRVReadiness.minNights) nights)")
                .font(GooseStyle.factNumber).foregroundStyle(StrandPalette.textPrimary)
        }
    }

    private func tierName(_ tier: ReadinessTier) -> LocalizedStringKey {
        switch tier {
        case .primed: return "Primed"
        case .normal: return "Normal"
        case .suppressed: return "Suppressed"
        }
    }
}

/// The full technical note behind an experiment, one tap away.
private struct TestCentreKnown: View {
    let text: Text
    @State private var open = false
    init(_ text: Text) { self.text = text }

    var body: some View {
        DisclosureGroup(isExpanded: $open) {
            text.font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Text("What is known so far").font(GooseStyle.button).foregroundStyle(StrandPalette.textPrimary)
                .frame(minHeight: GooseStyle.minHitTarget)
        }
        .tint(StrandPalette.textPrimary)
    }
}

/// A thick track with the normal band on it and a dot for the reading.
private struct TestCentreBand: View {
    let value: Double
    let normal: ClosedRange<Double>
    let hue: GooseHue

    var body: some View {
        let span = max(normal.upperBound - normal.lowerBound, 0.0001)
        let low = min(normal.lowerBound - span * 0.8, value - span * 0.2)
        let high = max(normal.upperBound + span * 0.6, value + span * 0.2)
        let from = GooseGraph.fraction(normal.lowerBound, in: low...high)
        let to = GooseGraph.fraction(normal.upperBound, in: low...high)
        let at = GooseGraph.fraction(value, in: low...high)
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(GooseStyle.trackOnHue).frame(height: 22)
                Capsule().fill(hue.mid).frame(width: max(22, w * (to - from)), height: 22).offset(x: w * from)
                Circle().fill(hue.strong).frame(width: 34, height: 34)
                    .overlay(Circle().strokeBorder(hue.pale, lineWidth: 4))
                    .offset(x: min(w - 34, max(0, w * at - 17)))
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 46)
        .accessibilityHidden(true)
    }
}
