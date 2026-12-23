import SwiftUI
import StrandDesign
import StrandAnalytics

// MARK: - Goose settings: using the app on an iPhone

struct SettingsIPhonePage: View {
    @State private var showDiagnostics = false

    var body: some View {
        SettingsPage(settingsText("Using NOOP on iPhone")) {
            SettingsExpiry()
            SettingsRows {
                fact("signature", .warm, "Re-signing",
                     settingsText("This is a sideloaded build, installed outside the App Store. It needs re-signing periodically: roughly every 7 days on a free Apple ID, about a year on a paid developer account."))
                fact("lock.open", .charge, "After a restart",
                     settingsText("After your iPhone reboots, unlock it once. Until you do, iOS keeps NOOP's files locked (Data Protection), so new history can't be written or synced."))
                fact("antenna.radiowaves.left.and.right", .rest, "Bluetooth in the background",
                     settingsText("Background Bluetooth has OS limits: iOS may pause NOOP when it's not in the foreground, so keep it open while syncing a fresh strap."))
                fact("exclamationmark.triangle", .effort, "Beta versions of iOS",
                     settingsText("On a beta version of iOS, things can break that work on the release build."))
            }
            SettingsRows {
                Button { showDiagnostics = true } label: {
                    SettingsGoRow(title: settingsText("Diagnostics"),
                                  note: settingsText("Device, iOS build, Data Protection and sideload status, for bug reports."),
                                  symbol: "stethoscope")
                }
                .buttonStyle(SettingsPressStyle())
            }
        }
        .sheet(isPresented: $showDiagnostics) {
            SettingsDiagnosticsSheet(onClose: { showDiagnostics = false })
        }
    }

    private func fact(_ symbol: String, _ hue: GooseHue, _ title: String.LocalizationValue, _ text: String) -> some View {
        HStack(alignment: .top, spacing: NoopMetrics.space3) {
            GooseSpot(symbol, hue: hue, size: 44)
            SettingsWords(title: settingsText(title), note: text)
        }
        .settingsRow()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - A sheet with a title and a close button

struct SettingsSheet<Content: View, Footer: View>: View {
    let title: String
    let note: String
    let onClose: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Text(note).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                    }
                    Spacer(minLength: NoopMetrics.space3)
                    GooseIconButton(symbol: "xmark", label: "Close", action: onClose)
                }
                content()
            }
            .padding(.horizontal, NoopMetrics.screenHPadding)
            .padding(.vertical, NoopMetrics.space6)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .safeAreaInset(edge: .bottom) {
            footer()
                .padding(.horizontal, NoopMetrics.screenHPadding)
                .padding(.vertical, NoopMetrics.space2)
                .background(StrandPalette.surfaceBase)
        }
        .background(StrandPalette.surfaceBase.ignoresSafeArea())
    }
}

/// The phone's own state for a bug report: a snapshot taken when the sheet opens, not a live monitor.
private struct SettingsDiagnosticsSheet: View {
    let onClose: () -> Void
    @State private var lines = IOSDiagnostics.capture().summaryLines()

    var body: some View {
        SettingsSheet(title: settingsText("Diagnostics"), note: settingsText("Attach this to a bug report."), onClose: onClose) {
            VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                if lines.isEmpty {
                    SettingsBody(settingsText("No iOS diagnostics available."))
                } else {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line).font(StrandFont.mono(12)).foregroundStyle(StrandPalette.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                }
            }
            .gooseBlock()
        } footer: {
            Button("Copy") { PlatformPasteboard.copy(lines.joined(separator: "\n")) }
                .buttonStyle(SettingsButtonStyle())
                .disabled(lines.isEmpty)
        }
    }
}

// MARK: - Steps estimate

/// `StepsCalibrationSheet` loads the days and works out the wording; this lays it out.
struct SettingsStepsPage: View {
    let is5MG: Bool
    /// The strap has been checked and holds no motion, with what to say about it.
    let noMotion: (lead: String, action: String)?
    let comparison: [StepsComparisonRow]
    let sampleMotion: Double?
    let sliderMax: Double
    @Binding var draftManual: Double
    let onClose: () -> Void
    @EnvironmentObject private var profile: ProfileStore

    var body: some View {
        SettingsSheet(title: settingsText("Calibrate your steps"),
                      note: is5MG ? settingsText("WHOOP 5.0 / MG · motion → steps") : settingsText("WHOOP 4.0 · motion → steps"),
                      onClose: onClose) {
            if let noMotion {
                SettingsWarning(title: settingsText("No motion synced yet"),
                                text: (noMotion.lead + "\n\n" + noMotion.action).gooseNamed,
                                symbol: "antenna.radiowaves.left.and.right.slash")
            }
            fit
            adjust
            GooseSectionTitle("Estimated vs your phone")
            accuracy
            GooseSectionTitle("How this works")
            VStack(alignment: .leading, spacing: 10) {
                Text(is5MG
                     ? settingsText("NOOP estimates your steps from your WHOOP's stored motion, calibrated to your phone's step count. It's an estimate, not a hardware step counter; normal WHOOP 5/MG history sync supplies the motion data.")
                     : settingsText("NOOP estimates your steps from your WHOOP's motion, calibrated to your phone's step count. It's an estimate, not a step counter. A WHOOP 4.0 doesn't transmit steps."))
                    .font(GooseStyle.body).foregroundStyle(StrandPalette.textPrimary)
                SettingsBody(settingsText("On the days your phone also counted steps, NOOP learns how much your motion maps to steps, then applies that to the strap-only days. The more matching days it has, the more it trusts the estimate."))
            }
            .fixedSize(horizontal: false, vertical: true)
            .gooseBlock()
        } footer: {
            Button("Done", action: onClose).buttonStyle(SettingsButtonStyle())
        }
        .noopSheetPresentation(largeFirst: true)
    }

    // MARK: The fit in use

    private var fit: some View {
        let manual = profile.stepsManualCoefficient > 0
        return VStack(alignment: .leading, spacing: 6) {
            Text("Current calibration").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            if manual || profile.stepsCalibrationCoefficient > 0 {
                GooseNumber(String(format: "%.1f", manual ? profile.stepsManualCoefficient : profile.stepsCalibrationCoefficient),
                            unit: settingsText("steps per motion unit"), font: GooseStyle.heroNumber)
                if manual {
                    line(settingsText("Source"), settingsText("Manual (you set this by hand)"))
                } else {
                    line(settingsText("Fitted from"), profile.stepsCalibrationSampleDays == 1
                         ? settingsText("1 day your phone also counted")
                         : settingsText("\(profile.stepsCalibrationSampleDays) days your phone also counted"))
                    GooseCompareBar(profile.stepsCalibrationConfidence, color: GooseHue.effort.strong, track: GooseStyle.trackOnHue)
                    line(settingsText("Confidence"), "\(StepsCalibrationFormat.confidenceLabel(profile.stepsCalibrationConfidence)) · \(Int((profile.stepsCalibrationConfidence * 100).rounded()))%")
                }
            } else {
                Text("Not calibrated yet").font(GooseStyle.tileNumber).foregroundStyle(StrandPalette.textPrimary)
                // Without strap motion, more phone days would not help, so the countdown would point at the wrong half.
                if noMotion == nil {
                    Text(StepsEstimateEngine.CalibrationStatus
                        .needsMoreDays(have: profile.stepsCalibrationSampleDays, need: StepsEstimateEngine.minCalibrationDays)
                        .headline.gooseNamed)
                        .font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
                    SettingsBody(settingsText("These are the days where your phone also counted steps, so NOOP can learn how your motion maps to steps. Or set the coefficient manually below."))
                }
            }
        }
        .gooseBlock(.effort, radius: GooseStyle.heroRadius)
    }

    // MARK: By hand

    private var adjust: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Adjust manually").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            GooseNumber(draftManual > 0 ? String(format: "%.1f", draftManual) : settingsText("Auto"),
                        unit: draftManual > 0 ? settingsText("steps / motion unit") : settingsText("fit from your phone"))
            Slider(value: $draftManual, in: 0...sliderMax, step: 0.5) {
                Text("Manual steps coefficient")
            } minimumValueLabel: {
                Text("Auto").font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
            } maximumValueLabel: {
                Text("High").font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
            } onEditingChanged: { editing in
                // Saved on release. A tiny drag snaps back to 0, so auto stays reachable.
                if !editing { profile.stepsManualCoefficient = draftManual < 0.5 ? 0 : draftManual }
            }
            .tint(GooseHue.effort.strong)
            .accessibilityValue(draftManual > 0
                                ? "\(String(format: "%.1f", draftManual)) steps per motion unit" : "Automatic")
            if let typical {
                line(settingsText("A typical recent day"), typical)
            }
            if draftManual > 0 {
                SettingsBody(settingsText("Takes effect on the next analytics pass (after the next sync)."))
            }
            SettingsBody(settingsText("Override the automatic fit with your own steps-per-motion value. Useful if your phone has no step history to learn from, or the estimate runs consistently high or low. Set it back to auto by dragging to the far left."))
        }
        .gooseBlock()
    }

    private var typical: String? {
        let coefficient = draftManual > 0 ? draftManual : profile.stepsCalibrationCoefficient
        guard let sampleMotion, coefficient > 0 else { return nil }
        let steps = StepsCalibrationSheet.grouped(Int((sampleMotion * coefficient).rounded()))
        return draftManual > 0 ? settingsText("≈ \(steps) steps at this setting") : settingsText("≈ \(steps) steps (auto)")
    }

    // MARK: How close it runs

    private var accuracy: some View {
        let most = Double(comparison.map { max($0.estimated, $0.actual) }.max() ?? 1)
        return VStack(alignment: .leading, spacing: 14) {
            if comparison.isEmpty {
                SettingsBody(settingsText("No days yet where both NOOP and your phone counted steps. Once your phone logs a few days alongside the strap, they'll appear here so you can see how close the estimate is."))
            } else {
                GooseKey([.init(settingsText("Estimate"), GooseHue.effort.strong), .init(settingsText("Phone"), GooseHue.plain.mid)])
                ForEach(comparison) { row in
                    VStack(alignment: .leading, spacing: 4) {
                        line(StepsCalibrationSheet.shortDay(row.day), String(format: "%+.0f%%", row.errorPct))
                        bar(row.estimated, of: most, color: GooseHue.effort.strong)
                        bar(row.actual, of: most, color: GooseHue.plain.mid)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(StepsCalibrationSheet.shortDay(row.day)): estimated \(row.estimated) steps, phone \(row.actual) steps, \(Int(row.errorPct.rounded())) percent difference")
                }
                SettingsBody(settingsText("These days are excluded from the estimate (your phone's real count is shown instead). They're here only so you can judge the estimate's accuracy."))
            }
        }
        .gooseBlock()
    }

    private func bar(_ steps: Int, of most: Double, color: Color) -> some View {
        HStack(spacing: NoopMetrics.space2) {
            GooseCompareBar(Double(steps) / most, color: color, height: 14)
            Text(StepsCalibrationSheet.grouped(steps)).font(GooseStyle.label).monospacedDigit()
                .foregroundStyle(StrandPalette.textPrimary)
                .frame(minWidth: 56, alignment: .trailing)
        }
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
            Spacer(minLength: NoopMetrics.space3)
            Text(value).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - Storage

/// `StorageView` measures and cleans; this lays it out.
struct SettingsStoragePage: View {
    let report: AppModel.StorageReport?
    let loading: Bool
    let cleaning: Bool
    let lastCleaned: String?
    let cleanUp: () -> Void

    var body: some View {
        SettingsPage(settingsText("Storage")) {
            if let report {
                footprint(report)
                cleaner(report)
            } else if loading {
                HStack(spacing: NoopMetrics.space2) {
                    ProgressView()
                    Text("Measuring…").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
                }
                .gooseBlock(.charge)
            } else {
                SettingsWarning(title: settingsText("Storage unavailable"),
                                text: settingsText("Couldn't read the local store right now. Try again in a moment."),
                                symbol: "internaldrive")
            }
            GooseSectionTitle("Why does this grow?")
            SettingsBody(settingsText("When you import an Apple Health or WHOOP export, iOS hands NOOP a private copy of the file. NOOP reads it, saves your data into the health database, then deletes the copy. Older builds didn't delete every copy. This screen reclaims any that were left behind."))
                .gooseBlock()
        }
    }

    private func footprint(_ r: AppModel.StorageReport) -> some View {
        let parts: [(name: String, bytes: Int64?, hue: GooseHue)] = [
            (settingsText("Health database"), r.db, .charge),
            (settingsText("Leftover import copies"), r.inbox, .effort),
            (settingsText("Import temp files"), r.importTemp, .warm)]
        let most = Double(max(1, parts.compactMap(\.bytes).max() ?? 1))
        return VStack(alignment: .leading, spacing: 14) {
            Text("On-device footprint").font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            ForEach(parts, id: \.name) { part in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(part.name).font(GooseStyle.caption).foregroundStyle(StrandPalette.textSecondary)
                        Spacer(minLength: NoopMetrics.space2)
                        Text(part.bytes.map(StorageView.format) ?? "–").font(GooseStyle.rowNumber)
                            .foregroundStyle(StrandPalette.textPrimary)
                    }
                    GooseCompareBar(Double(part.bytes ?? 0) / most, color: part.hue.strong, track: GooseStyle.trackOnHue)
                    if part.hue != .charge, (part.bytes ?? 0) > 0 {
                        Text("Reclaimable").font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .gooseBlock(.charge, radius: GooseStyle.heroRadius)
    }

    private func cleaner(_ r: AppModel.StorageReport) -> some View {
        let reclaimable = r.inbox + r.importTemp
        return VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            SettingsWords(title: settingsText("Clean up"), note: reclaimable > 0
                          ? settingsText("There's about \(StorageView.format(reclaimable)) of leftover import scratch space to reclaim. This never removes your imported data.")
                          : settingsText("Nothing to reclaim right now. NOOP already cleans up import scratch space automatically."))
            if let lastCleaned {
                Text(lastCleaned).font(GooseStyle.label).foregroundStyle(GooseHue.charge.strong)
            }
            Button(action: cleanUp) {
                HStack(spacing: NoopMetrics.space2) {
                    if cleaning { ProgressView().controlSize(.small).tint(StrandPalette.surfaceRaised) }
                    Text(cleaning ? "Cleaning up…" : "Clean up now")
                }
            }
            .buttonStyle(SettingsButtonStyle())
            .disabled(cleaning || reclaimable == 0)
            .accessibilityLabel("Clean up leftover import files")
        }
        .gooseBlock()
    }
}
