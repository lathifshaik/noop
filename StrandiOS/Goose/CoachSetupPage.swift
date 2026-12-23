import SwiftUI
import StrandDesign

/// Choosing who answers, shown until someone does.
struct CoachSetup: View {
    @Binding var draft: String
    @EnvironmentObject private var coach: AICoachEngine
    @AppStorage(GooseCharacter.storageKey) private var characterRaw = GooseCharacter.goose.rawValue
    @State private var key = ""
    @State private var typesModel = false
    @State private var typedModel = ""
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        intro
        GooseSectionTitle("1. Pick who answers")
        providers
        if coach.provider == .custom { server }
        GooseSectionTitle("2. Choose a model")
        models
        if coach.provider.usesKey {
            GooseSectionTitle("3. Add your key")
            keyBlock
        } else {
            GooseSectionTitle("3. Start")
            appleBlock
        }
        if let error = coach.errorText, !error.isEmpty { CoachProblem(text: error).gooseBlock(.effort) }
        CoachPrivacyNote(text: coach.copy.privacy)
        GooseSectionTitle("4. Ask your first question")
        firstQuestion
    }

    private var intro: some View {
        let character = GooseCharacter.resolve(characterRaw)
        return VStack(alignment: .leading, spacing: 0) {
            CharacterScene(character: character, pose: .named(.steady, for: character), mood: .steady,
                           height: 176, characterWidth: 190)
            VStack(alignment: .leading, spacing: NoopMetrics.space1) {
                Text("Connect a provider").font(GooseStyle.headline).foregroundStyle(StrandPalette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(coach.copy.setup).font(GooseStyle.body).foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(GooseStyle.blockPadding)
        }
        .background(StrandPalette.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: GooseStyle.heroRadius, style: .continuous))
    }

    // MARK: 1. Who

    private var providers: some View {
        VStack(spacing: NoopMetrics.space2) {
            tile(.appleIntelligence, note: String(localized: "Built in. No key needed."))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: NoopMetrics.space2),
                                     count: textSize.isAccessibilitySize ? 1 : 2), spacing: NoopMetrics.space2) {
                ForEach(AIProvider.allCases.filter { $0 != .appleIntelligence }) { tile($0) }
            }
        }
    }

    private func tile(_ provider: AIProvider, note: String? = nil) -> some View {
        let on = coach.provider == provider
        return Button { typesModel = false; coach.provider = provider } label: {
            HStack(spacing: NoopMetrics.space2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(provider == .custom ? String(localized: "Custom server") : provider.displayName)
                        .font(GooseStyle.name)
                    if let note { Text(note).font(GooseStyle.caption) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if on { Image(systemName: "checkmark").font(GooseStyle.name).accessibilityHidden(true) }
            }
            .foregroundStyle(on ? StrandPalette.surfaceRaised : StrandPalette.textPrimary)
            .padding(.horizontal, NoopMetrics.space4)
            .padding(.vertical, NoopMetrics.space2)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(on ? StrandPalette.textPrimary : GooseHue.rest.pale,
                        in: RoundedRectangle(cornerRadius: GooseStyle.cardRadius, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(LiquidPressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var server: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space4) {
            field(String(localized: "Server URL"), note: CoachCopy.serverNote) {
                TextField("http://localhost:11434/v1", text: $coach.customBaseURL)
                    .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .accessibilityLabel("Server URL")
                    .coachField()
            }
            field(String(localized: "Key header"),
                  note: String(localized: "Use Bearer for most local servers; use x-api-key for gateways that require the key in that header.")) {
                HStack(spacing: NoopMetrics.space2) {
                    ForEach(CustomAIAuthHeader.allCases) { header in
                        let on = coach.customAuthHeader == header
                        Button(header.displayName) { coach.customAuthHeader = header }
                            .buttonStyle(SettingsButtonStyle(tone: on ? .dark : .grey))
                            .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
        }
        .gooseBlock()
    }

    private func field(_ title: String, note: String, @ViewBuilder control: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(GooseStyle.name).foregroundStyle(StrandPalette.textPrimary)
            control()
            SettingsBody(note)
        }
    }

    // MARK: 2. Which model

    private var models: some View {
        VStack(spacing: NoopMetrics.space2) {
            if coach.provider == .appleIntelligence {
                ForEach(coach.availableModels, id: \.self) { id in
                    let on = coach.model == id
                    Button(coach.provider.modelName(id)) { coach.choose(model: id) }
                        .buttonStyle(SettingsButtonStyle(tone: on ? .dark : .grey))
                        .accessibilityAddTraits(on ? .isSelected : [])
                }
            } else {
                modelMenu
                if typesModel {
                    HStack(spacing: NoopMetrics.space2) {
                        TextField("Enter a model id", text: $typedModel)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .accessibilityLabel("Custom model id")
                            .coachField()
                            .onSubmit(useTypedModel)
                        Button("Use", action: useTypedModel).buttonStyle(SettingsButtonStyle(wide: false))
                            .disabled(trim(typedModel).isEmpty)
                            .accessibilityLabel("Use custom model")
                    }
                }
                Button("Refresh models") { Task { await coach.refreshModels() } }
                    .buttonStyle(SettingsButtonStyle(tone: .grey))
                    .disabled(!coach.hasKey)
            }
        }
        .gooseBlock()
    }

    private var modelMenu: some View {
        Menu {
            ForEach(coach.availableModels, id: \.self) { id in
                Button(id) { typesModel = false; coach.model = id }
            }
            Divider()
            Button("Custom…") {
                typesModel = true
                if typedModel.isEmpty { typedModel = coach.model }
            }
        } label: {
            HStack {
                Text(typesModel || coach.model.isEmpty ? String(localized: "Custom…") : coach.model)
                    .font(GooseStyle.name).lineLimit(1)
                Spacer()
                Image(systemName: "chevron.down").font(GooseStyle.noteStrong)
            }
            .foregroundStyle(StrandPalette.textPrimary)
            .padding(.horizontal, NoopMetrics.space4)
            .frame(minHeight: 48)
            .background(GooseStyle.track, in: Capsule())
            .contentShape(Capsule())
        }
        .accessibilityLabel("Model")
        .accessibilityValue(coach.model)
    }

    private func useTypedModel() {
        guard !trim(typedModel).isEmpty else { return }
        coach.setCustomModel(typedModel)
        typesModel = false
    }

    // MARK: 3. Connecting

    private var keyBlock: some View {
        let custom = coach.provider == .custom
        return VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            VStack(alignment: .leading, spacing: 6) {
                Text(custom ? "API key (optional)" : "API key").font(GooseStyle.name)
                    .foregroundStyle(StrandPalette.textPrimary)
                SecureField(custom ? String(localized: "Only if your server requires one")
                                   : String(localized: "Paste your \(coach.provider.displayName) API key"), text: $key)
                    .coachField()
                    .onSubmit(connect)
                    .accessibilityLabel("API key")
            }
            Button(custom ? "Connect" : "Save key", action: connect)
                .buttonStyle(SettingsButtonStyle())
                .disabled(trim(custom ? coach.customBaseURL : key).isEmpty)
        }
        .gooseBlock()
    }

    private func connect() {
        let typed = trim(key)
        if coach.provider == .custom {
            guard !trim(coach.customBaseURL).isEmpty else { return }
            if !typed.isEmpty { coach.setKey(typed) }
            key = ""
            coach.connectCustom()
        } else if !typed.isEmpty {
            coach.setKey(typed)
            key = ""
        }
    }

    private var appleBlock: some View {
        let problem = AppleIntelligence.problem(with: AppleCoachModel(rawValue: coach.model) ?? .onDevice)
        return VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            if let problem { CoachProblem(text: problem.message(on: .onDevice)) }
            Button("Use Apple Intelligence") { coach.connectApple() }
                .buttonStyle(SettingsButtonStyle())
                .disabled(problem != nil)
        }
        .gooseBlock(problem == nil ? .plain : .effort)
    }

    // MARK: 4. The first question

    private var firstQuestion: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            SettingsBody(String(localized: "Tap one and it will be waiting in the question box once you're connected."))
            CoachChips(prompts: CoachPrompts.suggestions) { draft = $0 }
            if !draft.isEmpty {
                Label(draft, systemImage: "checkmark").font(GooseStyle.name)
                    .foregroundStyle(StrandPalette.textPrimary)
            }
        }
        .gooseBlock(.charge)
    }

    private func trim(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}
