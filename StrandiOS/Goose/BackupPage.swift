import SwiftUI
import StrandDesign

/// Backup and sync on iPhone. The screen that owns it keeps the state, the file work and the confirmations.
struct BackupPage: View {
    let folder: String?
    let usesOwnFolder: Bool
    let lastMs: Int
    let busy: Bool
    /// Nil while the folder is being read.
    let snapshots: [FolderBackup.Snapshot]?
    @Binding var auto: Bool
    @Binding var keep: Int
    let dateText: (Int) -> String
    let agoText: (Int) -> String
    let chooseFolder: () -> Void
    let useOwnFolder: () -> Void
    let backUpNow: () -> Void
    let restore: (FolderBackup.Snapshot) -> Void

    @State private var chosen: FolderBackup.Snapshot?
    @State private var showsAll = false

    var body: some View {
        DataPage(title: "Backup and sync") {
            last
            if isStale { staleWarning }
            GooseSectionTitle("Where it goes")
            place
            SettingsWarning(title: settingsText("These backups are unencrypted"),
                            text: settingsText("If this folder syncs to Drive, Dropbox or iCloud, the readable file goes there as well. Only point it at a service you trust."),
                            symbol: "exclamationmark.triangle")
            GooseSectionTitle("On its own")
            schedule
            GooseSectionTitle("Go back to a backup")
            list
            if let chosen { restoreBlock(chosen) }
            SettingsNote(settingsText("After a restore, fully quit and reopen NOOP to load it."))
        }
    }

    // MARK: Last backup

    private var last: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Last backup").font(GooseStyle.name)
            Text(lastMs > 0 ? agoText(lastMs) : settingsText("No backup yet"))
                .font(.system(.largeTitle, weight: .heavy))
                .lineLimit(2).minimumScaleFactor(0.6)
            Text("A full copy, saved to a folder you choose.").font(GooseStyle.body)
                .foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let days = BackupDays(snapshots: snapshots ?? []) {
                days.padding(.top, NoopMetrics.space4)
            }
            Button(busy ? "Working…" : "Back up now", action: backUpNow)
                .buttonStyle(SettingsButtonStyle())
                .disabled(folder == nil || busy)
                .padding(.top, NoopMetrics.space4)
        }
        .foregroundStyle(StrandPalette.textPrimary)
        .gooseBlock(.oxygen, radius: GooseStyle.heroRadius)
    }

    /// On, with a folder, but the last backup that worked is days old. "No backup yet" is said above instead.
    private var isStale: Bool {
        auto && folder != nil && lastMs > 0
            && BackupSync.isBackupStale(lastBackupMs: lastMs, nowMs: Int(Date().timeIntervalSince1970 * 1000))
    }

    private var staleWarning: some View {
        SettingsWarning(title: settingsText("Auto-backup hasn't run in a few days"),
                        text: settingsText("Check the backup folder is still available. A moved or disconnected cloud folder stops backups silently."),
                        symbol: "exclamationmark.triangle")
    }

    // MARK: Folder

    private var place: some View {
        VStack(alignment: .leading, spacing: 14) {
            DataHead(symbol: "folder", title: settingsText("Backup folder"),
                     note: folder.map { settingsText("Saving to: \($0)") }
                        ?? settingsText("No folder chosen yet. Pick one your cloud app already syncs, or any local folder.")) {
                Button(folder == nil ? "Choose" : "Change", action: chooseFolder)
                    .buttonStyle(SettingsButtonStyle(tone: .grey, wide: false))
                    .accessibilityLabel(folder == nil ? "Choose folder" : "Change folder")
            }
            SettingsBody(settingsText("Tip: a folder in iCloud Drive syncs your backups to all your Apple devices, with no account setup. Google Drive and Dropbox folders work too."))
            if !usesOwnFolder {
                Button(settingsText("Use NOOP's own folder (browse in Files)"), action: useOwnFolder)
                    .buttonStyle(SettingsButtonStyle(tone: .grey))
            }
        }
        .disabled(busy)
        .gooseBlock()
    }

    // MARK: Schedule

    private var schedule: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space4) {
            Toggle(isOn: $auto) {
                SettingsWords(title: settingsText("Daily auto-backup"),
                              note: settingsText("About once a day, when you next open NOOP."))
            }
            .toggleStyle(.switch).tint(GooseHue.charge.strong)
            .disabled(folder == nil)
            VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                Text("Keep the last \(keep)").font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 6)], spacing: 6) {
                    ForEach(FolderBackup.keepOptions, id: \.self) { count in keepButton(count) }
                }
                SettingsBody(settingsText("That is about that many days. Older ones are removed, oldest first. If data ever corrupts, restore the newest."))
            }
        }
        .gooseBlock()
    }

    private func keepButton(_ count: Int) -> some View {
        let on = count == keep
        return Button { keep = count } label: {
            Text(verbatim: "\(count)").font(GooseStyle.rowNumber).monospacedDigit()
                .foregroundStyle(on ? StrandPalette.surfaceRaised : StrandPalette.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(on ? StrandPalette.textPrimary : GooseStyle.track,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(SettingsPressStyle())
        .accessibilityLabel("Keep the last \(count)")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Restore

    @ViewBuilder private var list: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space1) {
            if folder == nil {
                SettingsBody(settingsText("No folder chosen yet. Pick one your cloud app already syncs, or any local folder."))
            } else if let snapshots {
                if snapshots.isEmpty {
                    SettingsWords(title: settingsText("No backups found"),
                                  note: settingsText("There are no NOOP backups in your folder yet. Use Back up now first."))
                } else {
                    ForEach(showsAll ? snapshots : Array(snapshots.prefix(3))) { snap in row(snap) }
                    if snapshots.count > 3 {
                        Button(showsAll ? "Show fewer" : "Show all \(snapshots.count)") { showsAll.toggle() }
                            .font(GooseStyle.button).foregroundStyle(StrandPalette.textPrimary)
                            .frame(minHeight: GooseStyle.minHitTarget)
                    }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 58)
            }
        }
        .disabled(busy)
        .gooseBlock()
    }

    private func row(_ snap: FolderBackup.Snapshot) -> some View {
        let on = chosen == snap
        // A hand-named file with no date leads with its name, never with 1 January 1970.
        let title = snap.timeMs > 0 ? dateText(snap.timeMs) : snap.name
        return Button { chosen = on ? nil : snap } label: {
            HStack(spacing: NoopMetrics.space3) {
                Circle().fill(on ? GooseHue.charge.strong : GooseHue.plain.mid).frame(width: 28, height: 28)
                    .overlay { if on { Circle().fill(StrandPalette.surfaceRaised).frame(width: 12, height: 12) } }
                SettingsWords(title: title, note: snap.timeMs > 0 ? snap.name : nil)
            }
            .frame(minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(SettingsPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(snap.timeMs > 0 ? "Restore backup from \(title)" : "Restore backup \(title)")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func restoreBlock(_ snap: FolderBackup.Snapshot) -> some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            VStack(alignment: .leading, spacing: NoopMetrics.space1) {
                Text(snap.timeMs > 0 ? dateText(snap.timeMs) : snap.name).font(GooseStyle.cardTitle)
                    .foregroundStyle(StrandPalette.textPrimary)
                SettingsBody(settingsText("Replace this device's data with one of the backups in your folder. This overwrites current data, so back up first if you're unsure."))
            }
            SettingsButtons {
                Button { restore(snap) } label: {
                    Text("Restore").font(GooseStyle.button).foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(GooseHue.heart.solid, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(SettingsPressStyle())
                Button("Cancel") { chosen = nil }.buttonStyle(SettingsButtonStyle(tone: .white))
            }
            .disabled(folder == nil || busy)
        }
        .gooseBlock(.heart)
    }
}

/// The last seven days, ticked where a backup from that day is really in the folder.
private struct BackupDays: View {
    private let days: [(day: Date, saved: Bool)]

    /// Nothing to draw when no file carries a date.
    init?(snapshots: [FolderBackup.Snapshot]) {
        let calendar = Calendar.current
        let saved = Set(snapshots.filter { $0.timeMs > 0 }
            .map { calendar.startOfDay(for: Date(timeIntervalSince1970: Double($0.timeMs) / 1000)) })
        guard !saved.isEmpty else { return nil }
        let today = calendar.startOfDay(for: Date())
        days = (0..<7).reversed().compactMap { back in
            calendar.date(byAdding: .day, value: -back, to: today).map { ($0, saved.contains($0)) }
        }
    }

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, item in
                let today = index == days.count - 1
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(!item.saved ? GooseStyle.trackOnHue : today ? GooseHue.oxygen.solid : GooseHue.oxygen.mid)
                        .frame(height: 58)
                        .overlay {
                            if item.saved {
                                Image(systemName: "checkmark").font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(today ? Color.white : StrandPalette.textPrimary)
                            }
                        }
                    Text(item.day, format: .dateTime.weekday(.narrow))
                        .font(today ? GooseStyle.noteStrong : GooseStyle.note)
                        .foregroundStyle(today ? StrandPalette.textPrimary : StrandPalette.textSecondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Backups in your folder, last 7 days")
        .accessibilityValue(days.filter(\.saved).map { $0.day.formatted(.dateTime.weekday(.wide)) }
            .joined(separator: ", "))
    }
}
