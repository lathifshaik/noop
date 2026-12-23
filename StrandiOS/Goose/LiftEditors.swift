import SwiftUI
import StrandDesign
import WhoopStore

// MARK: - Lift editors: the parts their forms share

/// The way out and the way on, at the end of a form.
struct LiftFormButtons: View {
    let action: LocalizedStringKey
    var spoken: LocalizedStringKey?
    let enabled: Bool
    let cancel: () -> Void
    let perform: () -> Void

    var body: some View {
        LiftButtonPair {
            Button("Cancel", action: cancel).buttonStyle(LiftButtonStyle(kind: .light, height: 56))
            Button(action, action: perform).buttonStyle(LiftButtonStyle(height: 56))
                .disabled(!enabled)
                .accessibilityLabel(spoken ?? action)
        }
        .padding(.top, NoopMetrics.space2)
    }
}

/// Names used before, each a full-width row to take, with an optional way to forget it.
struct LiftSuggestions: View {
    let rows: [LiftExerciseRow]
    let adopt: (LiftExerciseRow) -> Void
    var forget: ((LiftExerciseRow) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Used before").font(GooseStyle.label).foregroundStyle(StrandPalette.textSecondary)
                .padding(.bottom, NoopMetrics.space1)
            ForEach(rows, id: \.id) { row in
                HStack(spacing: NoopMetrics.space2) {
                    Button { adopt(row) } label: { LiftExerciseSuggestionLabel(row: row) }
                    if let forget {
                        Button(role: .destructive) { forget(row) } label: {
                            Image(systemName: "trash").font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(StrandPalette.textSecondary)
                                .frame(width: GooseStyle.minHitTarget, height: GooseStyle.minHitTarget)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Forget this exercise")
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// One exercise of a program: its targets as tags, and the controls that move or remove it.
struct LiftProgramLine: View {
    let number: Int
    let item: LiftProgramItemRow
    let targets: [String]
    let canMoveUp: Bool
    let canMoveDown: Bool
    let edit: () -> Void
    let up: () -> Void
    let down: () -> Void
    let remove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space1) {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                    HStack(alignment: .firstTextBaseline, spacing: NoopMetrics.space2) {
                        Text("\(number)").font(GooseStyle.factNumber).foregroundStyle(GooseHue.effort.strong)
                            .monospacedDigit()
                        Text(item.exercise).font(GooseStyle.factNumber).foregroundStyle(StrandPalette.textPrimary)
                    }
                    if targets.isEmpty {
                        LiftCaption("No targets set")
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 6, alignment: .leading)],
                                  alignment: .leading, spacing: 6) {
                            ForEach(targets, id: \.self) {
                                LiftTag(text: Text(verbatim: $0), fill: GooseHue.effort.pale).minimumScaleFactor(0.7)
                            }
                        }
                    }
                    if let note = item.note, !note.isEmpty { LiftCaption(verbatim: note) }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: 0) {
                Button(action: edit) {
                    Text("Tap to edit").font(GooseStyle.unit).foregroundStyle(StrandPalette.textPrimary)
                        .frame(minHeight: GooseStyle.minHitTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityHidden(true)
                Spacer(minLength: 0)
                control("chevron.up", "Move up", up).disabled(!canMoveUp).opacity(canMoveUp ? 1 : 0.35)
                control("chevron.down", "Move down", down).disabled(!canMoveDown).opacity(canMoveDown ? 1 : 0.35)
                control("trash", "Remove exercise", remove)
            }
        }
        .buttonStyle(.plain)
        .gooseBlock(padding: 16)
    }

    private func control(_ symbol: String, _ label: LocalizedStringKey, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold))
                .foregroundStyle(StrandPalette.textPrimary)
                .frame(width: 48, height: GooseStyle.minHitTarget)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }
}
