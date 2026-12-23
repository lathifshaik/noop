import SwiftUI
import StrandDesign

/// Choose who lives on your Today screen. The big scene previews the character on a good day, a low day
/// and asleep; nothing is saved until the button at the bottom is pressed.
struct CharacterPicker: View {
    @AppStorage(GooseCharacter.storageKey) private var saved = GooseCharacter.goose.rawValue
    @Environment(\.dismiss) private var dismiss
    @State private var choice: GooseCharacter
    @State private var mood = CharacterMood.ready

    init(current: GooseCharacter) { _choice = State(initialValue: current) }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: NoopMetrics.space2), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                VStack(alignment: .leading, spacing: NoopMetrics.space1) {
                    Text("Choose your character").font(GooseStyle.screenTitle)
                        .foregroundStyle(StrandPalette.textPrimary).accessibilityAddTraits(.isHeader)
                    Text("They change with your scores. Swap any time.").font(GooseStyle.body)
                        .foregroundStyle(StrandPalette.textSecondary)
                }
                CharacterScene(character: choice, pose: .named(mood, for: choice), mood: mood,
                               height: 262, characterWidth: 270)
                    .clipShape(RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.displayName).font(GooseStyle.cardTitle).foregroundStyle(StrandPalette.textPrimary)
                    Text(choice.personality.trait).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                    Text("Tap to say hi. Hold and stroke to pet.").font(GooseStyle.label)
                        .foregroundStyle(StrandPalette.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                HStack(spacing: NoopMetrics.space2) {
                    moodButton(.ready, "Good day")
                    moodButton(.low, "Low day")
                    moodButton(.asleep, "Asleep")
                }
                LazyVGrid(columns: columns, spacing: NoopMetrics.space2) {
                    ForEach(GooseCharacter.allCases) { tile($0) }
                }
            }
            .padding(.horizontal, NoopMetrics.screenHPadding)
            .padding(.vertical, NoopMetrics.space6)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(StrandPalette.surfaceBase.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button {
                saved = choice.rawValue
                dismiss()
            } label: {
                Text("Use the \(choice.displayName.lowercased())").frame(maxWidth: .infinity)
            }
            .buttonStyle(GooseButtonStyle())
            .padding(.horizontal, NoopMetrics.screenHPadding)
            .padding(.vertical, NoopMetrics.space2)
            .background(StrandPalette.surfaceBase)
        }
        .sensoryFeedback(.selection, trigger: choice)
    }

    private func moodButton(_ value: CharacterMood, _ title: LocalizedStringKey) -> some View {
        Button { mood = value } label: {
            Text(title).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
        }
        .buttonStyle(GooseButtonStyle(filled: mood == value))
        .accessibilityAddTraits(mood == value ? .isSelected : [])
    }

    private func tile(_ character: GooseCharacter) -> some View {
        Button { choice = character } label: {
            VStack(spacing: NoopMetrics.space1) {
                CharacterView(character, mood: .steady, lively: false).padding(.horizontal, NoopMetrics.space2)
                Text(character.displayName).font(GooseStyle.label).foregroundStyle(StrandPalette.textPrimary)
            }
            .padding(.vertical, NoopMetrics.space2)
            .frame(maxWidth: .infinity)
            .background(GooseStyle.pickerTile, in: RoundedRectangle(cornerRadius: GooseStyle.tileRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: GooseStyle.tileRadius, style: .continuous)
                .strokeBorder(StrandPalette.textPrimary, lineWidth: choice == character ? 3 : 0))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(character.displayName)
        .accessibilityAddTraits(choice == character ? [.isButton, .isSelected] : .isButton)
    }
}
