import SwiftUI

struct ChallengeCardView: View {
    @ObservedObject var gameEngine: GameEngine
    var isLightMode: Bool = false
    /// Visible card height. The prompt sits at the top and the answers are pushed toward the
    /// bottom (thumb zone) so short questions fill the screen instead of leaving dead space.
    var minHeight: CGFloat = 0
    
    // Zone 3 AI / Anthropic / OpenAI typewriter state
    @State private var typewriterDone: Bool = false
    
    private var zone: ZoneType { gameEngine.currentZone }
    private var surge: CompanySurge { gameEngine.activeCompanySurge }
    
    private var isTypewriterActive: Bool {
        zone == .ai || surge == .anthropic || surge == .openai
    }
    
    private var shouldHideAnswerChoices: Bool {
        isTypewriterActive && !typewriterDone && !gameEngine.isAnswered
    }
    
    private var textPrimaryColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.surgeTextPrimary
        }
        return zone.textPrimaryColor(isLightMode: isLightMode)
    }
    
    private var textSecondaryColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.surgeTextSecondary
        }
        return zone.textSecondaryColor(isLightMode: isLightMode)
    }
    
    private var buttonTextColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.isLightSurge ? .black : .white
        }
        if zone == .product {
            return isLightMode ? .white : .black
        }
        return .white
    }
    
    private var buttonBgColor: Color {
        let surge = gameEngine.activeCompanySurge
        return surge != .none ? surge.primaryColor : zone.primaryColor(isLightMode: isLightMode)
    }
    
    var body: some View {
        Group {
            if let challenge = gameEngine.currentChallenge {
                zoneStyledCard(challenge: challenge)
            } else {
                loadingView
                    .frame(minHeight: minHeight, alignment: .center)
            }
        }
    }
    
    private var loadingView: some View {
        QuirkyAnalogyLoaderView(
            gameEngine: gameEngine,
            zone: zone,
            surge: gameEngine.activeCompanySurge,
            isLightMode: isLightMode
        )
    }
    
    // MARK: - Zone-Styled Card Wrapper
    
    @ViewBuilder
    private func zoneStyledCard(challenge: Challenge) -> some View {
        let content = cardContentInner(challenge: challenge)
        let surge = gameEngine.activeCompanySurge
        
        if surge != .none {
            surgeStyledCard(content: content, surge: surge)
        } else {
            switch zone {
            case .product:
                // NEUBRUTALISM: no card container — bold typography + styled options carry the aesthetic
                content
                    .padding(.vertical, 8)
            
        case .data:
            // SKEUOMORPHIC: no card container — green LED accents + raised option buttons carry the aesthetic
            content
                .padding(.vertical, 8)
            
        case .cloud:
            // LIQUID GLASS: individual floating glass elements (no monolithic card container)
            content
                .padding(.vertical, 8)
            
        case .ai:
            // CHAT INTERFACE: no traditional card, chat bubble layout
            content
                .padding(.vertical, 8)
            
        case .quant:
            // HFT TERMINAL PANEL: dark, thin amber borders
            content
                .padding(18)
                .background(Color(red: 0.06, green: 0.05, blue: 0.02).opacity(0.9))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.25), lineWidth: 1)
                )
                .overlay(
                    // Top accent line like a Bloomberg panel header
                    VStack {
                        Rectangle()
                            .fill(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.4))
                            .frame(height: 1.5)
                        Spacer()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                )
            
        case .terminal:
            // RAW TERMINAL: no card chrome, just content on black
            content
                .padding(.horizontal, 4)
                .padding(.vertical, 8)
            }
        }
    }
    
    @ViewBuilder
    private func surgeStyledCard(content: some View, surge: CompanySurge) -> some View {
        if surge == .anthropic || surge == .openai {
            content
                .padding(.vertical, 8)
        } else {
            VStack(spacing: 12) {
                surgeTopAccent(surge: surge, cornerRadius: 0)
                content
            }
            .padding(.vertical, 8)
        }
    }
    
    /// Per-company decorative accent at top of card
    @ViewBuilder
    private func surgeTopAccent(surge: CompanySurge, cornerRadius: CGFloat) -> some View {
        switch surge {
        case .google:
            // Material Design 4-color accent bar
            HStack(spacing: 0) {
                Rectangle().fill(Color(red: 0.26, green: 0.52, blue: 0.96)).frame(height: 3)
                Rectangle().fill(Color(red: 0.92, green: 0.26, blue: 0.21)).frame(height: 3)
                Rectangle().fill(Color(red: 0.98, green: 0.73, blue: 0.02)).frame(height: 3)
                Rectangle().fill(Color(red: 0.20, green: 0.66, blue: 0.33)).frame(height: 3)
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .microsoft:
            // Windows 11 Fluent 4-color bar
            HStack(spacing: 0) {
                Rectangle().fill(Color(red: 0.95, green: 0.31, blue: 0.13)).frame(height: 3)
                Rectangle().fill(Color(red: 0.50, green: 0.73, blue: 0.0)).frame(height: 3)
                Rectangle().fill(Color(red: 0.0, green: 0.47, blue: 0.83)).frame(height: 3)
                Rectangle().fill(Color(red: 1.0, green: 0.73, blue: 0.0)).frame(height: 3)
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .meta:
            // Threads/Instagram spectrum gradient bar
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.0, green: 0.4, blue: 1.0), Color(red: 0.63, green: 0.20, blue: 1.0), Color(red: 1.0, green: 0.20, blue: 0.40)],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .stripe:
            // Stripe indigo/cyan gradient bar
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.39, green: 0.35, blue: 0.96), Color(red: 0.0, green: 0.82, blue: 1.0)],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .robinhood:
            // Electric Neon Lime accent bar
            Rectangle()
                .fill(Color(red: 0.0, green: 1.0, blue: 0.53))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .amazon:
            // Amazon Smile Orange accent bar
            Rectangle()
                .fill(Color(red: 1.0, green: 0.6, blue: 0.0))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .cloudflare:
            // Security Orange accent bar
            Rectangle()
                .fill(Color(red: 0.95, green: 0.50, blue: 0.13))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .snowflake:
            // Ice Blue gradient bar
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.16, green: 0.71, blue: 0.91), Color(red: 0.80, green: 0.95, blue: 1.0)],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .databricks:
            // Flame Red-Orange bar
            Rectangle()
                .fill(Color(red: 1.0, green: 0.21, blue: 0.13))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .scale:
            // Synth Purple bar
            Rectangle()
                .fill(Color(red: 0.44, green: 0.07, blue: 0.91))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .blackrock:
            // Aladdin Gold line
            Rectangle()
                .fill(Color(red: 0.83, green: 0.69, blue: 0.22))
                .frame(height: 1.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .airbnb:
            // Rausch Pink accent bar
            Rectangle()
                .fill(Color(red: 1.0, green: 0.35, blue: 0.37))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .netflix:
            // Cinema Red accent
            Rectangle()
                .fill(Color(red: 0.90, green: 0.04, blue: 0.08))
                .frame(height: 2.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .spotify:
            // Green equalizer accent
            Rectangle()
                .fill(Color(red: 0.11, green: 0.84, blue: 0.38))
                .frame(height: 2)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .bloomberg:
            Rectangle()
                .fill(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.5))
                .frame(height: 1.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .anthropic:
            Rectangle()
                .fill(Color(red: 0.89, green: 0.84, blue: 0.76).opacity(0.4))
                .frame(height: 1.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .openai:
            Rectangle()
                .fill(Color(red: 0.06, green: 0.65, blue: 0.54))
                .frame(height: 2)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .citadel:
            Rectangle()
                .fill(Color(red: 0.3, green: 0.45, blue: 0.65).opacity(0.5))
                .frame(height: 2)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        case .janeStreet:
            Rectangle()
                .fill(Color(red: 0.0, green: 0.62, blue: 0.42).opacity(0.5))
                .frame(height: 1.5)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
        default:
            EmptyView()
        }
    }
    
    // MARK: - Card Content (shared inner layout)
    
    @ViewBuilder
    private func cardContentInner(challenge: Challenge) -> some View {
        if challenge.isLesson {
            LessonCardView(
                gameEngine: gameEngine,
                challenge: challenge,
                isLightMode: isLightMode
            )
            .frame(minHeight: cardInnerMinHeight, alignment: .top)
        } else if challenge.isInterviewOffer {
            if let offer = gameEngine.pendingOffer {
                InterviewOfferCardView(gameEngine: gameEngine, offer: offer, isLightMode: isLightMode)
                    .frame(minHeight: cardInnerMinHeight, alignment: .center)
            }
        } else if challenge.isSessionSummary {
            if let summary = gameEngine.shownSessionSummary {
                SessionSummaryCardView(summary: summary, isLightMode: isLightMode)
                    .frame(minHeight: cardInnerMinHeight, alignment: .center)
            }
        } else if challenge.isInterviewResult {
            if let result = gameEngine.shownInterviewResult {
                InterviewResultCardView(result: result, interviewsPassed: gameEngine.interviewsPassed, isLightMode: isLightMode)
                    .frame(minHeight: cardInnerMinHeight, alignment: .center)
            }
        } else {
            VStack(alignment: .leading, spacing: 18) {
                // Header Bar (Shows Question Type before answer, Pattern after answer)
                headerSection(challenge: challenge)
                
                // Question Title
                titleView(challenge: challenge)
                
                // Question Narrative (zone-specific rendering)
                descriptionView(challenge: challenge)
                
                // Beginner help: explain a new term the first few times it shows up
                TermHintView(challenge: challenge, color: textSecondaryColor)
                    .id(challenge.id)
                
                // Visual Tree & Graph Data Structure Diagram
                if let treeNodes = challenge.treeNodes, !treeNodes.isEmpty {
                    VisualDiagramView(
                        treeNodes: treeNodes,
                        diagramType: challenge.diagramType ?? "binary_tree",
                        zone: zone,
                        surge: surge,
                        isLightMode: isLightMode,
                        nodeAnnotations: challenge.diagramData
                    )
                }
                
                // Code block (non-bug hunt or formatted bug hunt)
                if !challenge.isBugHunt, let code = formattedCode(challenge: challenge), !code.isEmpty {
                    codeSection(code: code)
                }
                
                // Choice & Options Section (Dispatches to MCQ, Cloze, Short Answer, Complexity, Ordering, or Bug Hunt)
                answerChoiceSection(challenge: challenge)
                
                // Explanation & AI Actions Section
                if gameEngine.isAnswered {
                    explanationAndAISection(challenge: challenge)
                }
            }
            .frame(minHeight: cardInnerMinHeight, alignment: .top)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: gameEngine.isAnswered)
            .onChange(of: gameEngine.currentChallenge?.id) { _ in
                // Reset typewriter state for new question (active only for AI modes)
                typewriterDone = !isTypewriterActive
            }
            .onAppear {
                typewriterDone = !isTypewriterActive
            }
        }
    }
    
    /// Inner height budget after the zone/surge card chrome padding.
    private var cardInnerMinHeight: CGFloat {
        let chrome: CGFloat
        if surge != .none {
            chrome = (surge == .anthropic || surge == .openai) ? 16 : 31
        } else {
            chrome = zone == .quant ? 36 : 16
        }
        return max(0, minHeight - chrome)
    }
    
    // MARK: - Description View
    
    @ViewBuilder
    private func descriptionView(challenge: Challenge) -> some View {
        let desc = formattedDescription(challenge: challenge)
        let surge = gameEngine.activeCompanySurge
        
        if surge == .openai {
            openAiChatbotMessageView(description: desc)
        } else if surge == .anthropic {
            claudeChatbotMessageView(description: desc)
        } else {
            switch zone {
            case .cloud:
                cloudQuestionView(description: desc)
            case .ai:
                aiChatbotMessageView(description: desc)
            case .terminal:
                terminalPromptView(description: desc)
            case .quant:
                quantDataView(description: desc)
            default:
                FormattedMarkdownText(
                    rawText: desc,
                    font: .system(size: CardType.prompt, weight: .medium),
                    baseFontSize: CardType.prompt,
                    color: textPrimaryColor.opacity(0.95),
                    lineSpacing: 5
                )
            }
        }
    }
    
    // MARK: - Dynamic Answer Choice Dispatcher
    
    @ViewBuilder
    private func answerChoiceSection(challenge: Challenge) -> some View {
        Group {
            if challenge.isMultiPart, let parts = challenge.parts {
                multiPartSection(challenge: challenge, parts: parts)
            } else if challenge.isCloze {
                clozeSection(challenge: challenge)
            } else if challenge.isShortAnswer {
                shortAnswerSection(challenge: challenge)
            } else if challenge.isComplexity {
                complexitySection(challenge: challenge)
            } else if challenge.isOrdering {
                orderingSection(challenge: challenge)
            } else if challenge.isBugHunt {
                bugHuntSection(challenge: challenge)
            } else if let options = challenge.options {
                optionsSection(options: options, correctIndex: challenge.correctIndex ?? 0)
            }
        }
        .opacity(shouldHideAnswerChoices ? 0 : 1)
        .offset(y: shouldHideAnswerChoices ? 15 : 0)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: typewriterDone)
    }
    
    // MARK: - 0. Multi-Part Interview Follow-Up Section
    
    @ViewBuilder
    private func multiPartSection(challenge: Challenge, parts: [ChallengePart]) -> some View {
        let maxIdx = min(gameEngine.currentPartIndex, parts.count - 1)
        VStack(alignment: .leading, spacing: 18) {
            ForEach(0...maxIdx, id: \.self) { pIdx in
                // `parts` holds only the follow-ups (numbered from 2; the card itself is part 1),
                // so the total is the highest part number, not parts.count.
                multiPartRow(part: parts[pIdx], pIdx: pIdx, totalParts: max(parts.count, parts.map(\.partNumber).max() ?? 0))
            }
        }
    }
    
    @ViewBuilder
    private func multiPartRow(part: ChallengePart, pIdx: Int, totalParts: Int) -> some View {
        let isAnsweredPart = (gameEngine.partAnswersCorrect[pIdx] != nil)
        let isPartCorrect = (gameEngine.partAnswersCorrect[pIdx] == true)
        
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("PART \(part.partNumber)/\(totalParts)")
                    .font(.system(size: CardType.label, weight: .black, design: .monospaced))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(buttonBgColor)
                    .foregroundColor(buttonTextColor)
                    .cornerRadius(6)
                    .fixedSize()
                
                Text(part.title)
                    .font(.system(size: CardType.body, weight: .bold))
                    .foregroundColor(textPrimaryColor)
            }
            
            if !part.description.isEmpty {
                FormattedMarkdownText(
                    rawText: part.description,
                    font: .system(size: CardType.body, weight: .regular),
                    baseFontSize: CardType.body,
                    color: textPrimaryColor.opacity(0.9),
                    lineSpacing: 4
                )
            }
            
            if let code = part.code, !code.isEmpty {
                codeSection(code: code)
            }
            
            if let opts = part.options {
                VStack(spacing: 8) {
                    ForEach(0..<opts.count, id: \.self) { oIdx in
                        multiPartOptionButton(part: part, pIdx: pIdx, oIdx: oIdx, optionText: opts[oIdx], isAnsweredPart: isAnsweredPart)
                    }
                }
            }
            
            if isAnsweredPart, let explanation = part.explanation {
                HStack(alignment: .top, spacing: 6) {
                    Text(isPartCorrect ? "✓" : "×")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isPartCorrect ? .green : .red)
                    Text(explanation)
                        .font(.system(size: CardType.body - 2, weight: .regular))
                        .foregroundColor(textSecondaryColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 4)
            }
        }
        .padding(14)
        .background(isLightMode ? Color.black.opacity(0.04) : Color.black.opacity(0.25))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(buttonBgColor.opacity(0.35), lineWidth: 1)
        )
    }
    
    @ViewBuilder
    private func multiPartOptionButton(part: ChallengePart, pIdx: Int, oIdx: Int, optionText: String, isAnsweredPart: Bool) -> some View {
        let isSelected = (gameEngine.selectedOptionIndex == oIdx && gameEngine.currentPartIndex == pIdx)
        let isCorrectOpt = (oIdx == (part.correctIndex ?? 0))
        
        let optionBg: Color = {
            if !isAnsweredPart { return isLightMode ? Color.black.opacity(0.04) : Color.white.opacity(0.08) }
            if isCorrectOpt { return Color.green.opacity(0.25) }
            if isSelected { return Color.red.opacity(0.25) }
            return isLightMode ? Color.black.opacity(0.02) : Color.white.opacity(0.05)
        }()
        
        let optionStroke: Color = {
            if !isAnsweredPart { return isLightMode ? Color.black.opacity(0.12) : Color.white.opacity(0.15) }
            if isCorrectOpt { return Color.green }
            if isSelected { return Color.red }
            return Color.clear
        }()
        
        Button(action: {
            if !isAnsweredPart {
                HapticManager.shared.impact(.medium)
                gameEngine.submitPartAnswer(partIndex: pIdx, selectedOption: oIdx)
            }
        }) {
            HStack(spacing: 12) {
                FormattedMarkdownText(
                    rawText: optionText,
                    font: .system(size: CardType.option - 1, weight: .medium),
                    baseFontSize: CardType.option - 1,
                    color: textPrimaryColor,
                    lineSpacing: 2
                )
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(optionBg)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(optionStroke, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - 1. Cloze (Fill-in-the-Blank) Section
    
    @ViewBuilder
    private func clozeSection(challenge: Challenge) -> some View {
        if let options = challenge.options {
            let surge = gameEngine.activeCompanySurge
            FlowLayout(spacing: 10) {
                ForEach(0..<options.count, id: \.self) { idx in
                    let token = options[idx]
                    let isSelected = (gameEngine.selectedTokenIndex == idx)
                    let isCorrectToken = (idx == (challenge.correctIndex ?? 0))
                    
                    TokenPillView(
                        token: token,
                        index: idx,
                        isSelected: isSelected,
                        isCorrectToken: isCorrectToken,
                        isAnswered: gameEngine.isAnswered,
                        zone: zone,
                        surge: surge,
                        isLightMode: isLightMode,
                        onTap: {
                            if !gameEngine.isAnswered {
                                HapticManager.shared.selection()
                                gameEngine.submitClozeToken(tokenIndex: idx)
                            }
                        }
                    )
                }
            }
            .padding(.top, 6)
        }
    }
    
    // MARK: - 2. Short Answer / Code Trace Section
    
    @ViewBuilder
    private func shortAnswerSection(challenge: Challenge) -> some View {
        let surge = gameEngine.activeCompanySurge
        
        VStack(alignment: .leading, spacing: 12) {
            let isInputPhase = !gameEngine.isAnswered && !gameEngine.isAwaitingSelfGrade
            if (surge == .anthropic || surge == .openai) && isInputPhase {
                chatbotInputBar(surge: surge)
            } else if isInputPhase {
                VStack(alignment: .leading, spacing: 8) {
                    Text(challenge.type == "predict_output" ? "ENTER EXACT CODE OUTPUT:" : "TYPE YOUR ANSWER:")
                        .font(.system(size: 10, weight: .black, design: zone == .terminal ? .monospaced : .default))
                        .foregroundColor(textSecondaryColor)
                    
                    TextField(
                        challenge.type == "predict_output" ? "e.g. [1, 2, 3] or 42" : "Describe approach...",
                        text: $gameEngine.shortAnswerInput
                    )
                    .font(.system(size: CardType.option - 1, weight: .medium, design: .monospaced))
                    .padding(14)
                    .background(codeBackgroundColor)
                    .foregroundColor(textPrimaryColor)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(zone.primaryColor(isLightMode: isLightMode).opacity(0.4), lineWidth: 1)
                    )
                    
                    Button {
                        gameEngine.submitShortAnswer(text: gameEngine.shortAnswerInput)
                    } label: {
                        HStack {
                            if gameEngine.isEvaluatingAI {
                                ProgressView()
                                    .tint(buttonTextColor)
                                Text("Evaluating via Gemini AI...")
                            } else {
                                Image(systemName: "paperplane.fill")
                                Text("Submit Answer")
                            }
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(buttonTextColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(buttonBgColor)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .disabled(gameEngine.shortAnswerInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || gameEngine.isEvaluatingAI)
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("YOUR ANSWER:")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(textSecondaryColor)
                    
                    Text(gameEngine.shortAnswerInput)
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(gameEngine.isAwaitingSelfGrade ? textPrimaryColor : (gameEngine.isCorrect ? .green : .orange))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(codeBackgroundColor)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    
                    // Show expected answer for comparison
                    if let expected = challenge.expectedOutput ?? challenge.explanation {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("EXPECTED:")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(textSecondaryColor)
                            FormattedMarkdownText(
                                rawText: expected,
                                font: .system(size: 13, weight: .medium, design: .monospaced),
                                color: .green,
                                lineSpacing: 2
                            )
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(codeBackgroundColor)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                    }
                    
                    // AI feedback message
                    if let aiFeedback = gameEngine.aiFeedback {
                        HStack(spacing: 6) {
                            Image(systemName: gameEngine.aiEvalFailed ? "exclamationmark.triangle.fill" : "sparkles")
                                .foregroundColor(gameEngine.aiEvalFailed ? .orange : .purple)
                            FormattedMarkdownText(
                                rawText: aiFeedback,
                                font: .system(size: 13, weight: .medium),
                                color: textPrimaryColor,
                                lineSpacing: 2
                            )
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background((gameEngine.aiEvalFailed ? Color.orange : Color.purple).opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    
                    // Self-Grade: one-shot fallback when the answer couldn't be graded automatically
                    if gameEngine.isAwaitingSelfGrade {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("DID YOU GET THE CORE CONCEPT RIGHT?")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(textSecondaryColor)
                            
                            HStack(spacing: 10) {
                                Button {
                                    gameEngine.selfGradeShortAnswer(isCorrect: true)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "checkmark.circle.fill")
                                        Text("I Was Correct")
                                    }
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.green)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                
                                Button {
                                    gameEngine.selfGradeShortAnswer(isCorrect: false)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "xmark.circle.fill")
                                        Text("I Was Incorrect")
                                    }
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.red)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Chatbot Input Control Bar (Ask ChatGPT... / Reply to Claude...)
    
    @ViewBuilder
    private func chatbotInputBar(surge: CompanySurge) -> some View {
        HStack(spacing: 10) {
            Button(action: {}) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 32, height: 32)
                    .background(Color(white: 0.22))
                    .clipShape(Circle())
            }
            
            TextField(surge == .openai ? "Ask ChatGPT..." : "Reply to Claude...", text: $gameEngine.shortAnswerInput)
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.white)
                .onSubmit {
                    if !gameEngine.shortAnswerInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        gameEngine.submitShortAnswer(text: gameEngine.shortAnswerInput)
                    }
                }
            
            if surge == .anthropic {
                HStack(spacing: 4) {
                    Text("Sonnet 3.5")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                    Text("Medium")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundColor(Color(white: 0.55))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(white: 0.16))
                .clipShape(Capsule())
            }
            
            Image(systemName: "mic.fill")
                .font(.system(size: 14))
                .foregroundColor(Color(white: 0.7))
                .frame(width: 32, height: 32)
                .background(Color(white: 0.18))
                .clipShape(Circle())
            
            Button {
                if !gameEngine.shortAnswerInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    gameEngine.submitShortAnswer(text: gameEngine.shortAnswerInput)
                }
            } label: {
                if gameEngine.isEvaluatingAI {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: surge == .openai ? "waveform" : "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(surge == .openai ? .white : .black)
                }
            }
            .frame(width: 34, height: 34)
            .background(surge == .openai ? Color(red: 0.18, green: 0.50, blue: 0.96) : Color.white)
            .clipShape(Circle())
        }
        .padding(8)
        .background(Color(white: 0.12))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color(white: 0.22), lineWidth: 1)
        )
        .padding(.top, 4)
    }
    
    // MARK: - 3. Complexity Slider Section (restored from old PWA)
    
    @ViewBuilder
    private func complexitySection(challenge: Challenge) -> some View {
        let items = challenge.options ?? ["O(1)", "O(log n)", "O(n)", "O(n log n)", "O(n²)", "O(2ⁿ)"]
        let maxIdx = Double(items.count - 1)
        let currentIdx = Int(gameEngine.complexitySliderValue)
        let primary = zone.primaryColor(isLightMode: isLightMode)
        
        VStack(spacing: 16) {
            // Large centered value display
            Text(items[min(currentIdx, items.count - 1)])
                .font(.system(size: 28, weight: .black, design: .monospaced))
                .foregroundColor(
                    gameEngine.isAnswered
                    ? (gameEngine.isCorrect ? .green : .red)
                    : primary
                )
                .scaleEffect(gameEngine.complexitySliderChanged ? 1.08 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: gameEngine.complexitySliderValue)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            
            if !gameEngine.isAnswered {
                // Slider track
                VStack(spacing: 6) {
                    Slider(
                        value: $gameEngine.complexitySliderValue,
                        in: 0...maxIdx,
                        step: 1
                    ) {
                        EmptyView()
                    }
                    .tint(primary)
                    .onChange(of: gameEngine.complexitySliderValue) { _ in
                        HapticManager.shared.selection()
                        gameEngine.complexitySliderChanged = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            gameEngine.complexitySliderChanged = false
                        }
                    }
                    
                    // Tick labels below slider
                    HStack {
                        ForEach(0..<items.count, id: \.self) { idx in
                            Text(items[idx])
                                .font(.system(size: 9, weight: currentIdx == idx ? .black : .medium, design: .monospaced))
                                .foregroundColor(currentIdx == idx ? primary : textSecondaryColor.opacity(0.6))
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                
                // Submit button
                Button {
                    gameEngine.submitComplexity(index: currentIdx)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "scope")
                        Text("Submit Complexity")
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(buttonTextColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(buttonBgColor)
                    .clipShape(RoundedRectangle(cornerRadius: zone.optionCornerRadius))
                }
            } else {
                // Post-answer: show correct answer comparison
                let correctIdx = challenge.correctIndex ?? 0
                if !gameEngine.isCorrect && correctIdx < items.count {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Correct: \(items[correctIdx])")
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(Color.green.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(16)
        .background(codeBackgroundColor.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: zone == .product ? 4 : 12))
        .overlay(
            RoundedRectangle(cornerRadius: zone == .product ? 4 : 12)
                .stroke(primary.opacity(0.2), lineWidth: 1)
        )
    }
    
    // MARK: - 4. Ordering / Step Sorter Section
    
    @ViewBuilder
    private func orderingSection(challenge: Challenge) -> some View {
        OrderingSorterView(challenge: challenge, gameEngine: gameEngine, zone: zone, isLightMode: isLightMode)
    }
    
    // MARK: - 5. Bug Hunt Section
    
    @ViewBuilder
    private func bugHuntSection(challenge: Challenge) -> some View {
        let codeLines = (challenge.code ?? challenge.description)
            .components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "ant.fill")
                    .foregroundColor(.orange)
                Text("BUG HUNT: TAP THE BUGGY LINE OF CODE")
                    .font(.system(size: 10, weight: .black, design: zone == .terminal || zone == .quant ? .monospaced : .default))
                    .foregroundColor(.orange)
            }
            
            VStack(spacing: zone == .product ? 6 : 4) {
                ForEach(0..<codeLines.count, id: \.self) { lineIdx in
                    let isSelected = (gameEngine.selectedBugLineIndex == lineIdx)
                    let targetBugLine = challenge.correctLineIndex ?? (challenge.correctIndex ?? 0)
                    let isTargetLine = (lineIdx == targetBugLine)
                    
                    Button {
                        if !gameEngine.isAnswered {
                            HapticManager.shared.selection()
                            gameEngine.submitBugHuntLine(lineIndex: lineIdx)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Text(String(format: "%02d", lineIdx + 1))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(bugHuntLineNumberColor(isSelected: isSelected, isTargetLine: isTargetLine))
                            
                            Text(codeLines[lineIdx])
                                .font(.system(size: CardType.code, weight: .medium, design: .monospaced))
                                // Keep indentation readable: shrink long lines instead of wrapping them.
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .foregroundColor(bugHuntLineTextColor(isSelected: isSelected, isTargetLine: isTargetLine))
                            
                            Spacer()
                            
                            if gameEngine.isAnswered {
                                if isTargetLine {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(isSelected ? .white : Color(red: 0.13, green: 0.77, blue: 0.37))
                                } else if isSelected {
                                    Image(systemName: "ant.circle.fill")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(bugHuntLineBackground(isSelected: isSelected, isTargetLine: isTargetLine))
                        .clipShape(RoundedRectangle(cornerRadius: zone == .product ? 4 : (zone == .terminal ? 2 : 8)))
                        .overlay(
                            RoundedRectangle(cornerRadius: zone == .product ? 4 : (zone == .terminal ? 2 : 8))
                                .stroke(
                                    bugHuntLineBorderColor(isSelected: isSelected, isTargetLine: isTargetLine),
                                    lineWidth: bugHuntLineBorderWidth(isSelected: isSelected, isTargetLine: isTargetLine)
                                )
                        )
                        .shadow(
                            color: (zone == .product && !gameEngine.isAnswered) ? (isLightMode ? Color.black.opacity(0.8) : Color.white.opacity(0.12)) : Color.clear,
                            radius: 0,
                            x: (zone == .product && !gameEngine.isAnswered) ? 1.5 : 0,
                            y: (zone == .product && !gameEngine.isAnswered) ? 1.5 : 0
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(gameEngine.isAnswered)
                }
            }
        }
    }
    
    private func bugHuntLineBackground(isSelected: Bool, isTargetLine: Bool) -> Color {
        let surge = gameEngine.activeCompanySurge
        if gameEngine.isAnswered {
            if isSelected && isTargetLine {
                return Color(red: 0.13, green: 0.77, blue: 0.37)
            } else if isSelected {
                return Color(red: 0.92, green: 0.25, blue: 0.25)
            } else if isTargetLine {
                return Color.green.opacity(isLightMode ? 0.12 : 0.20)
            } else {
                return codeBackgroundColor.opacity(0.4)
            }
        } else if isSelected {
            if surge != .none {
                return surge.primaryColor.opacity(0.25)
            }
            switch zone {
            case .product:
                return isLightMode ? Color(red: 1.0, green: 0.95, blue: 0.80) : Color(red: 0.24, green: 0.20, blue: 0.12)
            default:
                return zone.primaryColor(isLightMode: isLightMode).opacity(0.25)
            }
        } else {
            return codeBackgroundColor
        }
    }
    
    private func bugHuntLineTextColor(isSelected: Bool, isTargetLine: Bool) -> Color {
        if gameEngine.isAnswered {
            if isSelected && (isTargetLine || !isTargetLine) {
                return .white
            } else if isTargetLine {
                return isLightMode ? Color(red: 0.05, green: 0.55, blue: 0.25) : Color(red: 0.25, green: 0.9, blue: 0.45)
            } else {
                return codeTextColor.opacity(0.4)
            }
        } else if isSelected {
            switch zone {
            case .product:
                return isLightMode ? Color.black : Color.white
            default:
                return isLightMode ? zone.primaryColor(isLightMode: true) : Color.white
            }
        } else {
            return codeTextColor
        }
    }
    
    private func bugHuntLineNumberColor(isSelected: Bool, isTargetLine: Bool) -> Color {
        if gameEngine.isAnswered {
            if isSelected {
                return .white.opacity(0.85)
            } else if isTargetLine {
                return Color(red: 0.13, green: 0.77, blue: 0.37)
            } else {
                return textSecondaryColor.opacity(0.3)
            }
        } else if isSelected {
            return zone.primaryColor(isLightMode: isLightMode)
        } else {
            return textSecondaryColor.opacity(isLightMode ? 0.65 : 0.45)
        }
    }
    
    private func bugHuntLineBorderColor(isSelected: Bool, isTargetLine: Bool) -> Color {
        if gameEngine.isAnswered {
            if isTargetLine && !isSelected {
                return Color(red: 0.13, green: 0.77, blue: 0.37)
            } else if isSelected && isTargetLine {
                return Color(red: 0.13, green: 0.77, blue: 0.37)
            } else if isSelected {
                return Color.red
            } else {
                return codeBorderColor.opacity(0.3)
            }
        } else if isSelected {
            switch zone {
            case .product:
                return isLightMode ? Color.black : Color.white
            default:
                return zone.primaryColor(isLightMode: isLightMode)
            }
        } else {
            return codeBorderColor
        }
    }
    
    private func bugHuntLineBorderWidth(isSelected: Bool, isTargetLine: Bool) -> CGFloat {
        if gameEngine.isAnswered {
            if isTargetLine || isSelected { return 2.0 }
            return 1.0
        } else if isSelected {
            return zone == .product ? 2.0 : 1.5
        } else {
            return zone == .product ? 1.5 : 1.0
        }
    }
    
    // MARK: - Post-Answer AI Explanation & Appeal Section
    
    @ViewBuilder
    private func explanationAndAISection(challenge: Challenge) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Standard Explanation
            if let explanation = challenge.explanation, !explanation.isEmpty {
                explanationSection(explanation: explanation)
            }
            
            if let followUp = challenge.followUp, !followUp.answer.isEmpty {
                FollowUpRevealView(followUp: followUp, accent: buttonBgColor, textPrimary: textPrimaryColor, textSecondary: textSecondaryColor)
                    .id(challenge.id)
            }
            
            // AI Action Container (Morphing button -> thinking -> AI card)
            aiExplanationContainer(challenge: challenge)
            
            // Contest / Dispute Appeal Button
            if !gameEngine.isCorrect && !gameEngine.wasContestedCreditAwarded {
                if !gameEngine.isContestingAnswer {
                    Button {
                        withAnimation {
                            gameEngine.isContestingAnswer = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text("🙋‍♂️")
                            Text("I still think I'm right (Dispute & Audit)")
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(textSecondaryColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.gray.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                } else {
                    // Contest Appeal Form
                    VStack(alignment: .leading, spacing: 8) {
                        Text("FILE AN APPEAL WITH G.A.L.E. AI")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundColor(.orange)
                        
                        TextEditor(text: $gameEngine.shortAnswerInput)
                            .font(.system(size: 12, design: .monospaced))
                            .frame(height: 70)
                            .padding(4)
                            .background(codeBackgroundColor)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.orange.opacity(0.4), lineWidth: 1))
                        
                        HStack {
                            Button("Cancel") {
                                withAnimation {
                                    gameEngine.isContestingAnswer = false
                                }
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.gray)
                            
                            Spacer()
                            
                            Button {
                                gameEngine.submitDisputeAppealWithAI(userReasoning: gameEngine.shortAnswerInput)
                            } label: {
                                HStack {
                                    if gameEngine.isSubmittingAppealAI {
                                        ProgressView()
                                            .tint(.white)
                                    }
                                    Text(gameEngine.isSubmittingAppealAI ? "Auditing..." : "Submit Appeal")
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.orange)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                            .disabled(gameEngine.shortAnswerInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || gameEngine.isSubmittingAppealAI)
                        }
                    }
                    .padding(12)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.orange.opacity(0.4), lineWidth: 1))
                }
            }
            
            // Appeal Status / Restored Credit Banner
            if let status = gameEngine.appealStatusMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: gameEngine.wasContestedCreditAwarded ? "checkmark.seal.fill" : "info.circle.fill")
                        .foregroundColor(gameEngine.wasContestedCreditAwarded ? .green : .orange)
                        .padding(.top, 2)
                    FormattedMarkdownText(
                        rawText: status,
                        font: .system(size: 12, weight: .semibold),
                        color: textPrimaryColor,
                        lineSpacing: 3
                    )
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(gameEngine.wasContestedCreditAwarded ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
    }
    
    // MARK: - Morphing Gemini AI Explanation Card Container
    
    @ViewBuilder
    private func aiExplanationContainer(challenge: Challenge) -> some View {
        let aiColor: Color = {
            let surge = gameEngine.activeCompanySurge
            if surge != .none { return surge.primaryColor }
            switch zone {
            case .ai: return .purple
            case .quant: return Color(red: 1.0, green: 0.72, blue: 0.08)
            case .terminal: return Color(red: 0.0, green: 1.0, blue: 0.25)
            case .data: return Color(red: 0.06, green: 0.8, blue: 0.6)
            case .cloud: return Color(red: 0.2, green: 0.6, blue: 1.0)
            case .product: return isLightMode ? Color(red: 0.2, green: 0.4, blue: 0.9) : Color(red: 0.6, green: 0.5, blue: 1.0)
            }
        }()
        
        let cardBg: Color = {
            let surge = gameEngine.activeCompanySurge
            if surge != .none { return surge.surgeOptionBackground }
            if isLightMode {
                return aiColor.opacity(0.08)
            } else {
                return Color(white: 0.08).opacity(0.9)
            }
        }()
        
        let cardBorder: Color = aiColor.opacity(0.35)
        
        if gameEngine.aiChoiceAnalysis == nil && !gameEngine.isAnalyzingChoiceAI {
            // Initial Trigger Button
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    gameEngine.explainChoiceWithAI()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 13, weight: .bold))
                    Text(
                        gameEngine.isCorrect
                        ? "Explain Why I'm Right (Solidify Logic)"
                        : "Explain Why I'm Wrong (AI Breakdown)"
                    )
                    .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(aiColor)
                .padding(.vertical, 11)
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity)
                .background(aiColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(cardBorder, lineWidth: 1)
                )
            }
        } else if gameEngine.isAnalyzingChoiceAI {
            // Morphing Thinking State in the same container location
            HStack(spacing: 10) {
                ProgressView()
                    .tint(aiColor)
                
                Text("G.A.L.E. AI is analyzing your choice...")
                    .font(.system(size: 13, weight: .semibold, design: zone == .terminal ? .monospaced : .default))
                    .foregroundColor(textPrimaryColor)
                
                Spacer()
                
                Image(systemName: "sparkles")
                    .foregroundColor(aiColor)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(cardBorder, lineWidth: 1)
            )
            .transition(.opacity.combined(with: .scale))
        } else if let choiceAnalysis = gameEngine.aiChoiceAnalysis {
            // Generated AI Analysis Card (The button has morphed into this card container)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .foregroundColor(aiColor)
                        Text("GEMINI AI ANALYSIS")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundColor(aiColor)
                    }
                    
                    Spacer()
                    
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            gameEngine.aiChoiceAnalysis = nil
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(textSecondaryColor.opacity(0.5))
                    }
                }
                
                FormattedMarkdownText(
                    rawText: choiceAnalysis,
                    font: .system(size: CardType.body - 1, weight: .regular),
                    baseFontSize: CardType.body - 1,
                    color: textPrimaryColor,
                    lineSpacing: 3
                )
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(cardBorder, lineWidth: 1.5)
            )
            .transition(.opacity.combined(with: .move(edge: .top)))
        } else {
            EmptyView()
        }
    }
    
    // MARK: - Title View
    
    @ViewBuilder
    private func titleView(challenge: Challenge) -> some View {
        let surge = gameEngine.activeCompanySurge
        let badgeText = (challenge.pattern?.uppercased() ?? "SYSTEMS").trimmingCharacters(in: .whitespacesAndNewlines)
        let rawTitle = challenge.title.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let isTitleDuplicate = rawTitle.caseInsensitiveCompare(badgeText) == .orderedSame
        
        if gameEngine.isAnswered || challenge.isOrdering || challenge.isBugHunt {
            if isTitleDuplicate && gameEngine.isAnswered {
                EmptyView()
            } else {
                Text(challenge.title)
                    .font(surge != .none
                        ? .system(size: 18, weight: .bold, design: surge.fontDesign)
                        : (zone == .terminal
                            ? .system(size: 18, weight: .bold, design: .monospaced)
                            : (zone == .quant
                                ? .system(size: 18, weight: .black, design: .monospaced)
                                : .system(size: 20, weight: .black))))
                    .foregroundColor(textPrimaryColor)
            }
        } else {
            switch zone {
            case .terminal:
                Text("$ ./run_scenario.sh")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25))
            case .quant:
                HStack(spacing: 6) {
                    Text("◆")
                        .font(.system(size: 10))
                        .foregroundColor(Color(red: 1.0, green: 0.72, blue: 0.08))
                    Text("TICKER #" + String(challenge.id.suffix(4)).uppercased())
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .foregroundColor(Color(red: 1.0, green: 0.72, blue: 0.08))
                }
            case .ai:
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.purple.opacity(0.3))
                        .frame(width: 8, height: 8)
                        .overlay(Circle().fill(Color.purple).frame(width: 4, height: 4))
                    Text("NEURAL QUERY")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundColor(.purple.opacity(0.7))
                }
            default:
                EmptyView()
            }
        }
    }
    

    

    
    // MARK: - OpenAI ChatGPT Chatbot Message View (iOS App Pixel-Perfect Clone)
    
    private func openAiChatbotMessageView(description: String) -> some View {
        OpenAiChatbotContainer(description: description, gameEngine: gameEngine) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                typewriterDone = true
            }
        }
    }
    
    // MARK: - Anthropic Claude Chatbot Message View (iOS App Pixel-Perfect Clone)
    
    private func claudeChatbotMessageView(description: String) -> some View {
        ClaudeChatbotContainer(description: description, gameEngine: gameEngine) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                typewriterDone = true
            }
        }
    }
    
    private func formattedDescription(challenge: Challenge) -> String {
        guard challenge.isCloze else { return challenge.description }
        if let idx = gameEngine.selectedTokenIndex, let opts = challenge.options, idx >= 0, idx < opts.count {
            return challenge.description.replacingOccurrences(of: "___", with: "**[ \(opts[idx]) ]**")
        }
        return challenge.description.replacingOccurrences(of: "___", with: "**[ _____ ]**")
    }
    
    private func formattedCode(challenge: Challenge) -> String? {
        guard let code = challenge.code else { return nil }
        guard challenge.isCloze else { return code }
        if let idx = gameEngine.selectedTokenIndex, let opts = challenge.options, idx >= 0, idx < opts.count {
            return code.replacingOccurrences(of: "___", with: "[ \(opts[idx]) ]")
        }
        return code.replacingOccurrences(of: "___", with: "[ _____ ]")
    }
    
    // MARK: - Zone 2: Liquid Glass Question View
    
    @ViewBuilder
    private func cloudQuestionView(description: String) -> some View {
        FormattedMarkdownText(
            rawText: description,
            font: .system(size: CardType.prompt, weight: .medium),
            baseFontSize: CardType.prompt,
            color: textPrimaryColor,
            lineSpacing: 5
        )
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.white.opacity(isLightMode ? 0.35 : 0.18), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.12), radius: 16, x: 0, y: 6)
    }
    
    // MARK: - Zone 3: AI Chatbot with Typewriter
    
    private func aiChatbotMessageView(description: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.purple.opacity(0.4), Color.purple.opacity(0.15)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: "brain.head.profile.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.purple)
                )
            
            VStack(alignment: .leading, spacing: 6) {
                Text("NEURAL_AGENT_v4.2")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundColor(.purple.opacity(0.6))
                
                TypewriterText(
                    fullText: description,
                    characterDelay: 0.010,
                    textColor: .white,
                    font: .system(size: CardType.prompt - 1, weight: .regular),
                    lineSpacing: 5,
                    onComplete: {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                            typewriterDone = true
                        }
                    }
                )
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.14, green: 0.08, blue: 0.22))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.purple.opacity(0.2), lineWidth: 1)
                    )
            )
        }
    }
    
    // MARK: - Zone 5: Terminal Prompt
    
    private func terminalPromptView(description: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("root@gales:~# cat scenario.txt")
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25))
            
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                FormattedMarkdownText(
                    rawText: description,
                    font: .system(size: CardType.prompt - 2, weight: .medium, design: .monospaced),
                    baseFontSize: CardType.prompt - 2,
                    color: Color(red: 0.3, green: 0.95, blue: 0.45),
                    lineSpacing: 4
                )
                
                Text("█")
                    .font(.system(size: CardType.prompt - 2, design: .monospaced))
                    .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25))
                    .opacity(0.7)
                    .modifier(BlinkingModifier())
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.black.opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Zone 4: Quant Data View
    
    private func quantDataView(description: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.72, blue: 0.08))
                    .frame(width: 6, height: 6)
                Text("MARKET DATA FEED")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundColor(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.6))
            }
            
            FormattedMarkdownText(
                rawText: description,
                font: .system(size: CardType.prompt - 2, weight: .medium, design: .monospaced),
                baseFontSize: CardType.prompt - 2,
                color: Color(red: 1.0, green: 0.85, blue: 0.55),
                lineSpacing: 4
            )
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    
    // MARK: - Header (badges — hidden before answer to save screen real estate)
    
    @ViewBuilder
    private func headerSection(challenge: Challenge) -> some View {
        // Question type badge is hidden before answering (matches old PWA behavior)
        // This saves ~30px of vertical space per question
        if gameEngine.isAnswered {
            HStack {
                let badgeText = challenge.pattern?.uppercased() ?? "SYSTEMS"
                
                switch zone {
                case .product:
                    Text(badgeText)
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(isLightMode ? .white : .black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(isLightMode ? Color.black : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 2))
                    
                case .terminal:
                    Text("[\(badgeText)]")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25))
                    
                case .quant:
                    Text("SECTOR: \(badgeText)")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(Color(red: 1.0, green: 0.72, blue: 0.08))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                    
                default:
                    Text(badgeText)
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(zone.primaryColor(isLightMode: isLightMode))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(zone.primaryColor(isLightMode: isLightMode).opacity(0.15))
                        .cornerRadius(5)
                }
                
                Spacer()
                
                Text(challenge.difficulty?.capitalized ?? "Medium")
                    .font(.system(size: 11, weight: .bold, design: zone == .terminal || zone == .quant ? .monospaced : .default))
                    .foregroundColor(textSecondaryColor)
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
    
    // MARK: - Code Section
    
    private func codeSection(code: String) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(code)
                .font(.system(size: CardType.code, weight: .medium, design: .monospaced))
                .foregroundColor(codeTextColor)
                .fixedSize(horizontal: true, vertical: true)
                .padding(14)
        }
        // Horizontal scroll views are vertically greedy/compressible; pin to the code's natural height
        // so long snippets are never clipped with "…".
        .fixedSize(horizontal: false, vertical: true)
        .background(codeBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: zone == .product ? 4 : (zone == .terminal ? 2 : 10)))
        .overlay(
            RoundedRectangle(cornerRadius: zone == .product ? 4 : (zone == .terminal ? 2 : 10))
                .stroke(codeBorderColor, lineWidth: zone == .product ? 2 : 1)
        )
    }
    
    private var codeTextColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.isLightSurge ? Color(red: 0.10, green: 0.12, blue: 0.16) : Color(red: 0.88, green: 0.92, blue: 0.98)
        }
        switch zone {
        case .product:
            // Neubrutalism: high contrast crisp dark charcoal in light mode, clean bright white in dark mode
            return isLightMode ? Color(red: 0.08, green: 0.08, blue: 0.12) : Color(red: 0.94, green: 0.95, blue: 0.98)
        case .data:
            // Skeuomorphic terminal green data stream
            return isLightMode ? Color(red: 0.04, green: 0.38, blue: 0.18) : Color(red: 0.20, green: 0.95, blue: 0.50)
        case .cloud:
            // Liquid cloud azure
            return isLightMode ? Color(red: 0.08, green: 0.28, blue: 0.70) : Color(red: 0.45, green: 0.75, blue: 1.0)
        case .ai:
            // Neural lilac / violet
            return Color(red: 0.80, green: 0.65, blue: 1.0)
        case .quant:
            // Bloomberg amber gold
            return Color(red: 1.0, green: 0.85, blue: 0.50)
        case .terminal:
            // Phosphor green
            return Color(red: 0.30, green: 1.0, blue: 0.45)
        }
    }
    
    private var codeBackgroundColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.surgeOptionBackground
        }
        switch zone {
        case .product:
            // Neubrutalism: clean light off-white in light mode, deep dark charcoal in dark mode
            return isLightMode ? Color(red: 0.95, green: 0.95, blue: 0.93) : Color(white: 0.06)
        case .data:
            // Skeuomorphic brushed slate / green
            return isLightMode ? Color(red: 0.88, green: 0.93, blue: 0.89) : Color(red: 0.02, green: 0.06, blue: 0.03)
        case .cloud:
            // Frosted cloud glass
            return isLightMode ? Color.white.opacity(0.55) : Color.white.opacity(0.06)
        case .ai:
            return Color(red: 0.10, green: 0.05, blue: 0.18)
        case .quant:
            return Color(red: 0.04, green: 0.03, blue: 0.01)
        case .terminal:
            return Color.black.opacity(0.6)
        }
    }
    
    private var codeBorderColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.surgeOptionBorderColor
        }
        switch zone {
        case .product:
            return isLightMode ? Color.black : Color.white.opacity(0.3)
        case .data:
            return isLightMode ? Color(red: 0.04, green: 0.72, blue: 0.38).opacity(0.35) : Color(red: 0.04, green: 0.90, blue: 0.45).opacity(0.25)
        case .cloud:
            return isLightMode ? Color.white.opacity(0.4) : Color.white.opacity(0.18)
        case .ai:
            return Color.purple.opacity(0.25)
        case .quant:
            return Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.2)
        case .terminal:
            return Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.2)
        }
    }
    
    // MARK: - Options Section (MCQ)
    
    private func optionsSection(options: [String], correctIndex: Int) -> some View {
        VStack(spacing: zone == .quant ? 8 : 12) {
            ForEach(0..<options.count, id: \.self) { index in
                let isSelected = (gameEngine.selectedOptionIndex == index)
                let isCorrectChoice = (index == correctIndex)
                let shouldShow = !gameEngine.isAnswered || isCorrectChoice || isSelected
                
                if shouldShow {
                    OptionRow(
                        index: index,
                        text: options[index],
                        isSelected: isSelected,
                        isCorrectChoice: isCorrectChoice,
                        isAnswered: gameEngine.isAnswered,
                        zone: zone,
                        surge: gameEngine.activeCompanySurge,
                        isLightMode: isLightMode,
                        onTap: {
                            if !gameEngine.isAnswered {
                                gameEngine.submitOptionAnswer(selectedIndex: index)
                            }
                        }
                    )
                }
            }
        }
        .padding(.top, 6)
    }
    
    // MARK: - Explanation Section
    
    private func explanationSection(explanation: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: gameEngine.isCorrect ? "lightbulb.fill" : "info.circle.fill")
                    .foregroundColor(explanationAccentColor)
                Text(zone == .terminal ? "[EXPLANATION]" : "EXPLANATION")
                    .font(.system(size: 11, weight: .black, design: zone == .terminal ? .monospaced : .default))
                    .foregroundColor(explanationAccentColor)
            }
            
            FormattedMarkdownText(
                rawText: explanation,
                font: .system(size: CardType.body, weight: .regular, design: zone == .terminal ? .monospaced : .default),
                baseFontSize: CardType.body,
                color: explanationTextColor,
                lineSpacing: 3
            )
        }
        .padding(14)
        .background(explanationBackground)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
    
    private var explanationAccentColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return gameEngine.isCorrect ? surge.primaryColor : .orange
        }
        switch zone {
        case .terminal:
            return gameEngine.isCorrect ? Color(red: 0.0, green: 1.0, blue: 0.25) : .orange
        case .quant:
            return gameEngine.isCorrect ? Color(red: 1.0, green: 0.72, blue: 0.08) : .orange
        default:
            return gameEngine.isCorrect ? (isLightMode ? .green : .yellow) : .orange
        }
    }
    
    private var explanationTextColor: Color {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            return surge.isLightSurge ? .black : .white
        }
        switch zone {
        case .terminal: return Color(red: 0.3, green: 0.95, blue: 0.45).opacity(0.85)
        case .quant: return Color(red: 1.0, green: 0.85, blue: 0.55).opacity(0.85)
        default: return isLightMode ? Color(red: 0.1, green: 0.1, blue: 0.1) : Color(white: 0.9)
        }
    }
    
    @ViewBuilder
    private var explanationBackground: some View {
        let surge = gameEngine.activeCompanySurge
        if surge != .none {
            let border = gameEngine.isCorrect ? surge.primaryColor : Color.orange
            RoundedRectangle(cornerRadius: surge.surgeCardCornerRadius)
                .fill(surge.surgeOptionBackground)
                .overlay(RoundedRectangle(cornerRadius: surge.surgeCardCornerRadius).stroke(border.opacity(0.4), lineWidth: 1.5))
        } else {
            let accentBorder = gameEngine.isCorrect ? Color.green.opacity(0.4) : Color.orange.opacity(0.4)
            switch zone {
            case .cloud:
                if #available(iOS 26.0, *) {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.clear)
                        .glassEffect(.regular.interactive())
                } else {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(.ultraThinMaterial)
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(accentBorder, lineWidth: 1))
                }
            case .product:
                RoundedRectangle(cornerRadius: 4)
                    .fill(isLightMode ? Color(red: 0.96, green: 0.98, blue: 0.96) : Color(white: 0.08))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(isLightMode ? Color.black : Color.white, lineWidth: 2))
            case .terminal:
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black.opacity(0.4))
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.2), lineWidth: 1))
            case .quant:
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.06, green: 0.05, blue: 0.02))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.2), lineWidth: 1))
            default:
                RoundedRectangle(cornerRadius: 10)
                    .fill(isLightMode ? Color(red: 0.95, green: 0.96, blue: 0.98) : Color(white: 0.08))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(accentBorder, lineWidth: 1))
            }
        }
    }
}

// MARK: - Blinking Cursor Modifier

struct BlinkingModifier: ViewModifier {
    @State private var isVisible = true
    
    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: isVisible)
            .onAppear { isVisible = false }
    }
}

// MARK: - Zone-Aware Option Row Component

struct OptionRow: View {
    let index: Int
    let text: String
    let isSelected: Bool
    let isCorrectChoice: Bool
    let isAnswered: Bool
    let zone: ZoneType
    var surge: CompanySurge = .none
    var isLightMode: Bool = false
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if zone == .terminal {
                    Text(">")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(labelColor)
                }
                
                FormattedMarkdownText(
                    rawText: text,
                    font: optionFont,
                    color: textColor,
                    lineSpacing: 2
                )
                
                Spacer()
                
                if isAnswered {
                    if isCorrectChoice {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(isSelected ? .white : Color(red: 0.13, green: 0.77, blue: 0.37))
                    } else if isSelected {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, zone == .quant ? 12 : 14)
            .background(backgroundStyle)
            .clipShape(RoundedRectangle(cornerRadius: surge != .none ? surge.surgeOptionCornerRadius : zone.optionCornerRadius))
            .overlay(overlayStyle)
            .shadow(color: shadowColor, radius: shadowRadius, x: shadowX, y: shadowY)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var optionFont: Font {
        if surge != .none {
            return .system(size: CardType.option, weight: .semibold, design: surge.fontDesign)
        }
        switch zone {
        case .terminal: return .system(size: CardType.option - 2, weight: .medium, design: .monospaced)
        case .quant: return .system(size: CardType.option - 2, weight: .semibold, design: .monospaced)
        default: return .system(size: CardType.option, weight: .semibold)
        }
    }
    
    // MARK: - Background
    
    @ViewBuilder
    private var backgroundStyle: some View {
        if isAnswered {
            if surge != .none {
                if isSelected && isCorrectChoice {
                    surge.primaryColor.opacity(0.3)
                } else if isSelected {
                    Color.red.opacity(0.25)
                } else if isCorrectChoice {
                    Color.green.opacity(0.12)
                } else {
                    surge.surgeOptionBackground.opacity(0.2)
                }
            } else {
                if isSelected && isCorrectChoice {
                    Color(red: 0.13, green: 0.77, blue: 0.37)
                } else if isSelected {
                    Color(red: 0.92, green: 0.25, blue: 0.25)
                } else if isCorrectChoice {
                    isLightMode ? Color.green.opacity(0.08) : Color.green.opacity(0.12)
                } else {
                    isLightMode ? Color(white: 0.92).opacity(0.5) : Color(white: 0.1).opacity(0.5)
                }
            }
        } else if surge != .none {
            surge.surgeOptionBackground
        } else {
            switch zone {
            case .product:
                // Neubrutalism: flat pastel fills per option index
                neubrutalistOptionFill
                
            case .data:
                // Skeuomorphic: raised 3D button gradient
                LinearGradient(
                    colors: isLightMode
                        ? [Color(red: 0.96, green: 0.98, blue: 0.96), Color(red: 0.89, green: 0.93, blue: 0.90)]
                        : [Color(red: 0.10, green: 0.15, blue: 0.10), Color(red: 0.06, green: 0.10, blue: 0.07)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
            case .cloud:
                if isLightMode {
                    Color.white.opacity(0.45)
                        .background(.ultraThinMaterial)
                } else {
                    Color.white.opacity(0.08)
                        .background(.ultraThinMaterial)
                }
                
            case .ai:
                // Chat bubble pill
                Color(red: 0.12, green: 0.06, blue: 0.20)
                
            case .quant:
                // HFT order pill
                Color(red: 0.10, green: 0.08, blue: 0.03)
                
            case .terminal:
                // Terminal: minimal
                Color.black.opacity(0.3)
            }
        }
    }
    
    // Neubrutalism pastel fills
    @ViewBuilder
    private var neubrutalistOptionFill: some View {
        let pastels: [Color] = isLightMode
            ? [
                Color(red: 1.0, green: 0.95, blue: 0.80),  // warm yellow
                Color(red: 0.82, green: 0.92, blue: 1.0),  // sky blue
                Color(red: 1.0, green: 0.88, blue: 0.90),  // pink
                Color(red: 0.85, green: 1.0, blue: 0.88),  // mint
                Color(red: 0.94, green: 0.88, blue: 1.0),  // lavender
              ]
            : [
                Color(red: 0.20, green: 0.18, blue: 0.10),
                Color(red: 0.10, green: 0.15, blue: 0.20),
                Color(red: 0.20, green: 0.12, blue: 0.13),
                Color(red: 0.12, green: 0.20, blue: 0.13),
                Color(red: 0.16, green: 0.12, blue: 0.20),
              ]
        pastels[index % pastels.count]
    }
    
    // MARK: - Overlay / Border
    
    @ViewBuilder
    private var overlayStyle: some View {
        let cr = surge != .none ? surge.surgeOptionCornerRadius : zone.optionCornerRadius
        
        if isAnswered {
            if isCorrectChoice && !isSelected {
                // Outlined in green when correct choice was NOT selected by user
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color(red: 0.13, green: 0.77, blue: 0.37), lineWidth: 2.5)
            } else if isSelected && isCorrectChoice {
                RoundedRectangle(cornerRadius: cr)
                    .stroke(surge != .none ? surge.primaryColor : Color(red: 0.13, green: 0.77, blue: 0.37), lineWidth: 2)
            } else if isSelected {
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color.red, lineWidth: 2)
            } else if surge != .none {
                RoundedRectangle(cornerRadius: cr)
                    .stroke(surge.surgeOptionBorderColor.opacity(0.2), lineWidth: 1)
            } else {
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color.clear, lineWidth: 0)
            }
        } else if surge != .none {
            RoundedRectangle(cornerRadius: cr)
                .stroke(surge.surgeOptionBorderColor, lineWidth: surge.surgeCardBorderWidth > 0 ? surge.surgeCardBorderWidth : 1)
        } else {
            switch zone {
            case .product:
                // Neubrutalism: thick black border
                RoundedRectangle(cornerRadius: cr)
                    .stroke(isLightMode ? Color.black : Color.white, lineWidth: 2.5)
                
            case .data:
                // Skeuomorphic: double border (highlight top, shadow bottom)
                ZStack {
                    RoundedRectangle(cornerRadius: cr)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(isLightMode ? 0.6 : 0.12),
                                    Color.black.opacity(isLightMode ? 0.15 : 0.3)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.5
                        )
                }
                
            case .cloud:
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color.white.opacity(isLightMode ? 0.40 : 0.18), lineWidth: 1)
                
            case .ai:
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color.purple.opacity(0.25), lineWidth: 1)
                
            case .quant:
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.2), lineWidth: 1)
                
            case .terminal:
                RoundedRectangle(cornerRadius: cr)
                    .stroke(Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.15), lineWidth: 1)
            }
        }
    }
    
    // MARK: - Colors
    
    private var labelColor: Color {
        if isAnswered {
            if isSelected { return .white }
            if isCorrectChoice { return Color(red: 0.13, green: 0.77, blue: 0.37) }
            return isLightMode ? Color(white: 0.5) : Color(white: 0.4)
        }
        if surge != .none { return surge.primaryColor }
        return zone.primaryColor(isLightMode: isLightMode)
    }
    
    private var textColor: Color {
        if isAnswered {
            if isSelected { return .white }
            if isCorrectChoice { return isLightMode ? Color(red: 0.05, green: 0.55, blue: 0.25) : Color(red: 0.25, green: 0.9, blue: 0.45) }
            return isLightMode ? Color(white: 0.4) : Color(white: 0.5)
        }
        if surge != .none {
            return surge.surgeTextPrimary
        }
        switch zone {
        case .terminal: return Color(red: 0.3, green: 0.95, blue: 0.45)
        case .quant: return Color(red: 1.0, green: 0.85, blue: 0.55)
        default: return isLightMode ? Color(red: 0.1, green: 0.1, blue: 0.1) : .white
        }
    }
    
    // MARK: - Shadows
    
    private var shadowColor: Color {
        guard !isAnswered else { return .clear }
        switch zone {
        case .product:
            // Neubrutalism: hard offset shadow
            return isLightMode ? Color.black.opacity(0.9) : Color.white.opacity(0.15)
        case .data:
            // Skeuomorphic: soft drop shadow
            return isLightMode ? Color.black.opacity(0.2) : Color.black.opacity(0.5)
        default:
            return .clear
        }
    }
    
    private var shadowRadius: CGFloat {
        switch zone {
        case .product: return 0    // Hard shadow
        case .data: return 4       // Soft shadow
        default: return 0
        }
    }
    
    private var shadowX: CGFloat {
        switch zone {
        case .product: return 3
        default: return 0
        }
    }
    
    private var shadowY: CGFloat {
        switch zone {
        case .product: return 3
        case .data: return 3
        default: return 0
        }
    }
}

// MARK: - Step Sorter (Ordering) View Component

struct OrderingSorterView: View {
    let challenge: Challenge
    @ObservedObject var gameEngine: GameEngine
    let zone: ZoneType
    var isLightMode: Bool = false
    
    @State private var placedIndices: [Int] = []
    @State private var availablePool: [Int] = []
    
    private var options: [String] {
        challenge.options ?? []
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down.circle.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(zone.primaryColor(isLightMode: isLightMode))
                Text("ORDERING: ARRANGE EXECUTION PIPELINE")
                    .font(.system(size: 10, weight: .black, design: zone == .terminal ? .monospaced : .default))
                    .foregroundColor(zone.primaryColor(isLightMode: isLightMode))
            }
            
            // Slots (Target Sequence)
            VStack(spacing: 6) {
                ForEach(0..<options.count, id: \.self) { slotIdx in
                    HStack(spacing: 10) {
                        Text("\(slotIdx + 1)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor((zone == .data || zone == .quant || zone == .terminal || (zone == .product && !isLightMode)) ? .black : .white)
                            .frame(width: 24, height: 24)
                            .background(zone.primaryColor(isLightMode: isLightMode))
                            .clipShape(Circle())
                        
                        if slotIdx < placedIndices.count {
                            let originalIdx = placedIndices[slotIdx]
                            Text(options[originalIdx])
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(gameEngine.isAnswered ? .white : zone.textPrimaryColor(isLightMode: isLightMode))
                                .multilineTextAlignment(.leading)
                            
                            Spacer()
                            
                            if !gameEngine.isAnswered {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            } else if originalIdx == slotIdx {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.white)
                            } else {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white)
                            }
                        } else {
                            Text("Tap available step below...")
                                .font(.system(size: 13, weight: .regular))
                                .foregroundColor(zone.textSecondaryColor(isLightMode: isLightMode).opacity(0.5))
                            Spacer()
                        }
                    }
                    .padding(10)
                    .background(
                        gameEngine.isAnswered
                        ? (slotIdx < placedIndices.count ? (placedIndices[slotIdx] == slotIdx ? Color.green : Color.red) : Color.gray.opacity(0.1))
                        : (slotIdx < placedIndices.count ? zone.primaryColor(isLightMode: isLightMode).opacity(0.15) : Color.black.opacity(0.2))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(zone.primaryColor(isLightMode: isLightMode).opacity(0.3), lineWidth: 1)
                    )
                    .onTapGesture {
                        if !gameEngine.isAnswered, slotIdx < placedIndices.count {
                            let removed = placedIndices.remove(at: slotIdx)
                            availablePool.append(removed)
                        }
                    }
                }
            }
            
            // Available Pool
            if !availablePool.isEmpty && !gameEngine.isAnswered {
                Text("Available Steps:")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(zone.textSecondaryColor(isLightMode: isLightMode))
                
                VStack(spacing: 6) {
                    ForEach(availablePool, id: \.self) { poolIdx in
                        Button {
                            if let pos = availablePool.firstIndex(of: poolIdx) {
                                availablePool.remove(at: pos)
                                placedIndices.append(poolIdx)
                                
                                // Auto-submit when all slots filled
                                if placedIndices.count == options.count {
                                    gameEngine.submitOrdering(orderedIndices: placedIndices)
                                }
                            }
                        } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(zone.primaryColor(isLightMode: isLightMode))
                                Text(options[poolIdx])
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(zone.textPrimaryColor(isLightMode: isLightMode))
                                    .multilineTextAlignment(.leading)
                                Spacer()
                            }
                            .padding(10)
                            .background(zone.primaryColor(isLightMode: isLightMode).opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(zone.primaryColor(isLightMode: isLightMode).opacity(0.2), lineWidth: 1)
                            )
                        }
                    }
                }
            }
        }
        .onAppear {
            setupPool()
        }
        .onChange(of: challenge.id) { _ in
            setupPool()
        }
    }
    
    private func setupPool() {
        let count = challenge.options?.count ?? 0
        placedIndices = []
        availablePool = Array(0..<count).shuffled()
    }
}

// MARK: - Spinning & Breathing Terracotta Claude Logo Component

struct ClaudeSpinningLogo: View {
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 1.0
    var isSpeaking: Bool = true
    var size: CGFloat = 28
    
    var body: some View {
        Image("ClaudeLogo")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .rotationEffect(.degrees(isSpeaking ? rotation : 0))
            .scaleEffect(isSpeaking ? scale : 1.0)
            .onChange(of: isSpeaking) { newValue in
                if newValue {
                    startAnimation()
                } else {
                    withAnimation(.easeOut(duration: 0.3)) {
                        rotation = 0
                        scale = 1.0
                    }
                }
            }
            .onAppear {
                if isSpeaking {
                    startAnimation()
                }
            }
    }
    
    private func startAnimation() {
        withAnimation(.linear(duration: 10.0).repeatForever(autoreverses: false)) {
            rotation = 360
        }
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
            scale = 1.15
        }
    }
}

// MARK: - Claude Chatbot Container Component

struct ClaudeChatbotContainer: View {
    let description: String
    @ObservedObject var gameEngine: GameEngine
    var onTypewriterComplete: (() -> Void)? = nil
    @State private var isTyping: Bool = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1. Spinning Terracotta Logo + Claude Serif Narrative Text (Side-by-side top left)
            HStack(alignment: .top, spacing: 12) {
                ClaudeSpinningLogo(isSpeaking: isTyping && !gameEngine.isAnswered, size: 28)
                    .padding(.top, 2)
                
                TypewriterText(
                    fullText: description,
                    characterDelay: 0.010,
                    textColor: .white,
                    font: .system(size: CardType.prompt + 1, weight: .regular, design: .serif),
                    lineSpacing: 5,
                    onComplete: {
                        isTyping = false
                        onTypewriterComplete?()
                    }
                )
            }
        }
        .onChange(of: description) { _ in
            isTyping = true
        }
    }
}

// MARK: - OpenAI ChatGPT Chatbot Container Component

struct OpenAiChatbotContainer: View {
    let description: String
    @ObservedObject var gameEngine: GameEngine
    var onTypewriterComplete: (() -> Void)? = nil
    @State private var isTyping: Bool = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1. ChatGPT System Font Response Text
            TypewriterText(
                fullText: description,
                characterDelay: 0.010,
                textColor: .white,
                font: .system(size: CardType.prompt, weight: .regular),
                lineSpacing: 4,
                onComplete: {
                    isTyping = false
                    onTypewriterComplete?()
                }
            )
        }
        .onChange(of: description) { _ in
            isTyping = true
        }
    }
}

// MARK: - Flow Layout for Token Pills

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxWidth: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > width && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            maxWidth = max(maxWidth, currentX - spacing)
        }
        
        return CGSize(width: maxWidth, height: currentY + lineHeight)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX: CGFloat = bounds.minX
        var currentY: CGFloat = bounds.minY
        var lineHeight: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: .unspecified)
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

// MARK: - Skeuomorphic & Zone-Specific Token Pill View Component

struct TokenPillView: View {
    let token: String
    let index: Int
    let isSelected: Bool
    let isCorrectToken: Bool
    let isAnswered: Bool
    let zone: ZoneType
    let surge: CompanySurge
    let isLightMode: Bool
    let onTap: () -> Void
    
    private var primaryColor: Color {
        surge != .none ? surge.primaryColor : zone.primaryColor(isLightMode: isLightMode)
    }
    
    private var pillCornerRadius: CGFloat {
        if surge != .none {
            return surge.surgeOptionCornerRadius
        }
        switch zone {
        case .product: return 4
        case .data: return 10
        case .cloud: return 16
        case .ai: return 14
        case .quant: return 4
        case .terminal: return 2
        }
    }
    
    private var pillFont: Font {
        if surge != .none {
            return .system(size: CardType.option - 1, weight: .bold, design: surge.fontDesign)
        }
        switch zone {
        case .terminal, .quant:
            return .system(size: CardType.option - 2, weight: .bold, design: .monospaced)
        default:
            return .system(size: CardType.option - 1, weight: .bold, design: .default)
        }
    }
    
    private var tokenLabel: String {
        if zone == .terminal {
            return "[ \(token) ]"
        }
        return token
    }
    
    private var backgroundColor: Color {
        if isAnswered {
            if isCorrectToken {
                return Color(red: 0.04, green: 0.82, blue: 0.40)
            }
            if isSelected {
                return Color(red: 0.92, green: 0.20, blue: 0.25)
            }
            return isLightMode ? Color.black.opacity(0.04) : Color.white.opacity(0.06)
        }
        if isSelected {
            if surge != .none {
                return primaryColor
            }
            switch zone {
            case .product:
                return isLightMode ? Color.black : Color.white
            case .data:
                return Color(red: 0.04, green: 0.85, blue: 0.42)
            case .cloud:
                return Color(red: 0.35, green: 0.65, blue: 1.0)
            case .ai:
                return Color(red: 0.66, green: 0.33, blue: 0.97)
            case .quant:
                return Color(red: 1.0, green: 0.72, blue: 0.08)
            case .terminal:
                return Color(red: 0.0, green: 1.0, blue: 0.25)
            }
        }
        
        if surge != .none {
            return primaryColor.opacity(isLightMode ? 0.12 : 0.18)
        }
        switch zone {
        case .product:
            return isLightMode ? Color(white: 0.94) : Color(white: 0.16)
        case .data:
            return isLightMode ? Color(red: 0.88, green: 0.94, blue: 0.89) : Color(red: 0.06, green: 0.16, blue: 0.09)
        case .cloud:
            return isLightMode ? Color.white.opacity(0.6) : Color.white.opacity(0.10)
        case .ai:
            return Color(red: 0.16, green: 0.09, blue: 0.28)
        case .quant:
            return Color(red: 0.20, green: 0.15, blue: 0.04)
        case .terminal:
            return Color.black
        }
    }
    
    private var textColor: Color {
        if isAnswered {
            if isCorrectToken { return (zone == .terminal || zone == .quant) ? .black : .white }
            if isSelected { return .white }
            return isLightMode ? Color(white: 0.5) : Color(white: 0.4)
        }
        if isSelected {
            if surge != .none {
                return surge.isLightSurge ? .black : .white
            }
            switch zone {
            case .product:
                return isLightMode ? .white : .black
            case .data, .cloud, .quant, .terminal:
                return .black
            case .ai:
                return .white
            }
        }
        if surge != .none {
            return primaryColor
        }
        switch zone {
        case .product:
            return isLightMode ? .black : .white
        case .data:
            return isLightMode ? Color(red: 0.02, green: 0.50, blue: 0.25) : Color(red: 0.04, green: 0.90, blue: 0.45)
        case .cloud:
            return isLightMode ? Color(red: 0.10, green: 0.35, blue: 0.80) : Color(red: 0.45, green: 0.70, blue: 1.0)
        case .ai:
            return Color(red: 0.85, green: 0.65, blue: 1.0)
        case .quant:
            return Color(red: 1.0, green: 0.82, blue: 0.35)
        case .terminal:
            return Color(red: 0.0, green: 1.0, blue: 0.25)
        }
    }
    
    private var strokeColor: Color {
        if isAnswered {
            if isCorrectToken { return Color(red: 0.04, green: 0.82, blue: 0.40) }
            if isSelected { return Color(red: 0.92, green: 0.20, blue: 0.25) }
            return Color.clear
        }
        if isSelected {
            return surge != .none ? primaryColor : (zone == .product ? (isLightMode ? .black : .white) : primaryColor)
        }
        if surge != .none {
            return primaryColor.opacity(0.4)
        }
        switch zone {
        case .product:
            return isLightMode ? Color.black : Color.white.opacity(0.6)
        case .data:
            return Color(red: 0.04, green: 0.85, blue: 0.42).opacity(0.4)
        case .cloud:
            return Color.white.opacity(isLightMode ? 0.4 : 0.25)
        case .ai:
            return Color.purple.opacity(0.4)
        case .quant:
            return Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.5)
        case .terminal:
            return Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.4)
        }
    }
    
    private var strokeWidth: CGFloat {
        if isSelected || isCorrectToken {
            return zone == .product ? 2.5 : 2.0
        }
        return zone == .product ? 2.0 : 1.0
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                if isAnswered {
                    if isCorrectToken {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                    } else if isSelected {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                
                Text(LocalizedStringKey(tokenLabel))
                    .font(pillFont)
            }
            .padding(.horizontal, zone == .terminal ? 12 : 14)
            .padding(.vertical, 10)
            .background(backgroundColor)
            .foregroundColor(textColor)
            .clipShape(RoundedRectangle(cornerRadius: pillCornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: pillCornerRadius)
                    .stroke(strokeColor, lineWidth: strokeWidth)
            )
            .shadow(
                color: (isSelected && zone == .ai) ? Color.purple.opacity(0.5) :
                       (isSelected && zone == .product) ? (isLightMode ? Color.black.opacity(0.2) : Color.white.opacity(0.2)) : Color.clear,
                radius: isSelected ? 6 : 0,
                x: (zone == .product && !isSelected) ? 2 : 0,
                y: (zone == .product && !isSelected) ? 2 : 0
            )
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isAnswered)
    }
}

// MARK: - Quirky Analogy Between-Swipe Interstitial Loader

struct QuirkyAnalogyLoaderView: View {
    @ObservedObject var gameEngine: GameEngine
    let zone: ZoneType
    var surge: CompanySurge = .none
    var isLightMode: Bool = false
    
    @ObservedObject private var analogyManager = AnalogyManager.shared
    
    private var accentColor: Color {
        surge != .none ? surge.primaryColor : zone.primaryColor(isLightMode: isLightMode)
    }
    
    private var textPrimaryColor: Color {
        surge != .none ? (surge.isLightSurge ? .black : .white) : zone.textPrimaryColor(isLightMode: isLightMode)
    }
    
    private var textSecondaryColor: Color {
        surge != .none ? (surge.isLightSurge ? Color.black.opacity(0.6) : Color.white.opacity(0.7)) : zone.textSecondaryColor(isLightMode: isLightMode)
    }
    
    @State private var pulseScale: CGFloat = 1.0
    
    private var isQuestionReady: Bool {
        gameEngine.isNextChallengeReady
    }
    
    var body: some View {
        let currentAnalogy = analogyManager.currentItem
        let pool = analogyManager.displayedPool
        let currentIndex = pool.firstIndex(where: { $0.id == currentAnalogy.id }) ?? 0
        
        VStack(spacing: 18) {
            Spacer().frame(height: 16)
            
            // Animated Header Orb with Floating Emoji
            ZStack {
                Circle()
                    .fill(accentColor.opacity(isQuestionReady ? 0.20 : 0.12))
                    .frame(width: 72, height: 72)
                
                Circle()
                    .stroke(accentColor.opacity(isQuestionReady ? 0.65 : 0.35), lineWidth: isQuestionReady ? 2.5 : 2)
                    .frame(width: 72, height: 72)
                    .scaleEffect(isQuestionReady ? 1.0 : pulseScale)
                    .opacity(isQuestionReady ? 1.0 : (2.0 - Double(pulseScale)))
                
                Text(currentAnalogy.emoji)
                    .font(.system(size: 34))
                    .scaleEffect(isQuestionReady ? 1.0 : (pulseScale * 0.95))
            }
            .onAppear {
                updatePulseState()
            }
            .onChange(of: isQuestionReady) { _ in
                updatePulseState()
            }
            
            // Analogy Content: hook first, explanation on tap (a tiny moment of recall while waiting)
            VStack(spacing: 8) {
                Text(analogyManager.currentMatchesFocus ? "ABOUT \(currentAnalogy.tag)" : currentAnalogy.tag)
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .tracking(1.2)
                    .foregroundColor(accentColor)
                
                // Relatable Daily Life Hook
                Text(currentAnalogy.hook)
                    .font(.system(size: CardType.prompt + 2, weight: .bold, design: zone == .terminal || zone == .quant ? .monospaced : .default))
                    .foregroundColor(textPrimaryColor)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
                    .padding(.horizontal, 16)
                
                if isExplanationRevealed {
                    Text(currentAnalogy.explanation)
                        .font(.system(size: CardType.body, weight: .regular))
                        .foregroundColor(textSecondaryColor)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3.5)
                        .padding(.horizontal, 16)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    Label("Guess why, then tap", systemImage: "hand.tap.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(accentColor)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(accentColor.opacity(0.14)))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { isExplanationRevealed = true }
                HapticManager.shared.selection()
            }
            .onChange(of: currentAnalogy.id) { _ in isExplanationRevealed = false }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(isExplanationRevealed ? "" : "Reveals the explanation")
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
            .id(currentAnalogy.id)
            
            // Seamless Scanning Indicator
            HStack(spacing: 6) {
                ForEach(0..<max(pool.count, 4), id: \.self) { idx in
                    Capsule()
                        .fill(idx == currentIndex ? accentColor : accentColor.opacity(0.2))
                        .frame(width: idx == currentIndex ? 18 : 6, height: 4)
                        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: currentIndex)
                }
            }
            .padding(.top, 4)
            
            Spacer().frame(height: 16)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .contentShape(Rectangle())
        .onAppear {
            analogyManager.prepareForDisplay()
            analogyManager.preparePresentation(zone: zone, surge: surge)
            isOnScreen = true
            // Only count it as "seen" if it stayed up long enough to actually read.
            let shownId = analogyManager.currentItem.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                if isOnScreen && analogyManager.currentItem.id == shownId {
                    analogyManager.markCurrentSeen()
                }
            }
        }
        .onDisappear {
            isOnScreen = false
        }
    }
    
    @State private var isOnScreen = false
    @State private var isExplanationRevealed = false
    
    private func updatePulseState() {
        if isQuestionReady {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                pulseScale = 1.0
            }
        } else {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulseScale = 1.18
            }
        }
    }
}


