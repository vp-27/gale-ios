import SwiftUI

/// Masterclass lesson as a short story-style deck: one idea per page, swipe or tap through,
/// ending in a "Practice it" button that queues a question on this pattern.
///   1. The idea   (what it is, when to reach for it, mental model)
///   2. Watch it   (step-through visualizer)
///   3. Recipe     (the steps, in order)
///   4. Template   (code you'd write in an interview + complexity)
///   5. Gotchas    (common mistakes)
struct LessonCardView: View {
    @ObservedObject var gameEngine: GameEngine
    let challenge: Challenge
    var isLightMode: Bool = false

    @State private var page: Int = 0

    private enum Page: Hashable { case idea, watch, recipe, template, gotchas }

    private var zone: ZoneType { gameEngine.currentZone }
    private var surge: CompanySurge { gameEngine.activeCompanySurge }
    private var payload: LessonPayload? { challenge.lessonPayload }
    private var pattern: String { challenge.pattern ?? cleanedTitle }

    private var pages: [Page] {
        var out: [Page] = [.idea]
        if let steps = payload?.steps, !steps.isEmpty { out.append(.watch) }
        if let recipe = payload?.recipeSteps, !recipe.isEmpty { out.append(.recipe) }
        if let code = payload?.codeTemplate, !code.isEmpty { out.append(.template) }
        if let pitfalls = payload?.pitfalls, !pitfalls.isEmpty { out.append(.gotchas) }
        return out
    }
    private var currentPage: Page { pages[min(page, pages.count - 1)] }
    private var isLastPage: Bool { page >= pages.count - 1 }

    // MARK: Theme

    private var accent: Color { surge != .none ? surge.primaryColor : zone.primaryColor(isLightMode: isLightMode) }
    private var textPrimary: Color { surge != .none ? surge.surgeTextPrimary : zone.textPrimaryColor(isLightMode: isLightMode) }
    private var textSecondary: Color { surge != .none ? surge.surgeTextSecondary : zone.textSecondaryColor(isLightMode: isLightMode) }
    private var isDarkSurface: Bool { surge != .none ? !surge.isLightSurge : (!isLightMode || zone.forcesDarkMode) }
    private var panel: Color { isDarkSurface ? Color.white.opacity(0.07) : Color.black.opacity(0.04) }
    private var buttonText: Color {
        if surge != .none { return surge.isLightSurge ? .black : .white }
        return zone == .product ? (isLightMode ? .white : .black) : .white
    }
    private var design: Font.Design { zone == .terminal || zone == .quant ? .monospaced : .default }

    private var cleanedTitle: String {
        challenge.title
            .replacingOccurrences(of: "Masterclass: ", with: "")
            .replacingOccurrences(of: "Masterclass - ", with: "")
            .replacingOccurrences(of: "[MASTERCLASS] ", with: "")
    }

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            progressHeader

            Group {
                switch currentPage {
                case .idea: ideaPage
                case .watch: watchPage
                case .recipe: recipePage
                case .template: templatePage
                case .gotchas: gotchasPage
                }
            }
            .id(currentPage)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))

            Spacer(minLength: 12)

            footer
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    let dx = value.translation.width, dy = value.translation.height
                    guard abs(dx) > 50, abs(dx) > abs(dy) * 1.5 else { return }
                    dx < 0 ? next() : back()
                }
        )
        .onChange(of: challenge.id) { _ in page = 0 }
        #if DEBUG
        .onAppear { page = min(max(0, UserDefaults.standard.integer(forKey: "debugLessonPage")), pages.count - 1) }
        #endif
    }

    // MARK: Header (story-style progress)

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 4) {
                ForEach(pages.indices, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= page ? accent : accent.opacity(0.2))
                        .frame(height: 4)
                        .onTapGesture { go(to: idx) }
                }
            }
            HStack(spacing: 6) {
                Image(systemName: "graduationcap.fill")
                Text("MASTERCLASS · \(pattern.uppercased())")
                    .lineLimit(1)
                Spacer()
                Text(pageLabel(currentPage))
            }
            .font(.system(size: 11, weight: .black, design: .monospaced))
            .foregroundColor(accent)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Masterclass on \(pattern), page \(page + 1) of \(pages.count): \(pageLabel(currentPage))")
    }

    private func pageLabel(_ p: Page) -> String {
        switch p {
        case .idea: return "THE IDEA"
        case .watch: return "WATCH IT"
        case .recipe: return "RECIPE"
        case .template: return "TEMPLATE"
        case .gotchas: return "GOTCHAS"
        }
    }

    // MARK: Pages

    private var ideaPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Image(systemName: PatternCatalog.symbol(for: pattern))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(accent)
                    .frame(width: 60, height: 60)
                    .background(RoundedRectangle(cornerRadius: 16).fill(accent.opacity(0.15)))
                Text(cleanedTitle)
                    .font(.system(size: 28, weight: .heavy, design: design))
                    .foregroundColor(textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            FormattedMarkdownText(
                rawText: challenge.description,
                font: .system(size: CardType.prompt, weight: .medium),
                baseFontSize: CardType.prompt,
                color: textPrimary,
                lineSpacing: 5
            )

            if let signals = payload?.whenToUse, !signals.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    sectionLabel("REACH FOR IT WHEN YOU SEE", icon: "eye.fill")
                    ForEach(signals, id: \.self) { signal in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(accent)
                            Text(signal)
                                .font(.system(size: CardType.body, weight: .semibold))
                                .foregroundColor(textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            if let intuition = payload?.coreIntuition, !intuition.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.yellow)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MENTAL MODEL")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundColor(.yellow)
                        Text(intuition)
                            .font(.system(size: CardType.body, weight: .semibold))
                            .foregroundColor(textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.yellow.opacity(0.12)))
            }
        }
    }

    @ViewBuilder
    private var watchPage: some View {
        if let payload {
            VStack(alignment: .leading, spacing: 12) {
                LessonVisualizerView(payload: payload, zone: zone, surge: surge, isLightMode: isLightMode)
            }
        }
    }

    private var recipePage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("The recipe")
                .font(.system(size: 26, weight: .heavy, design: design))
                .foregroundColor(textPrimary)
            ForEach(Array((payload?.recipeSteps ?? []).enumerated()), id: \.offset) { idx, raw in
                let text = raw.replacingOccurrences(of: #"^\d+[\.\)]\s*"#, with: "", options: .regularExpression)
                HStack(alignment: .top, spacing: 12) {
                    Text("\(idx + 1)")
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundColor(buttonText)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(accent))
                    FormattedMarkdownText(
                        rawText: text,
                        font: .system(size: CardType.body + 1, weight: .medium),
                        baseFontSize: CardType.body + 1,
                        color: textPrimary,
                        lineSpacing: 4
                    )
                    .padding(.top, 4)
                }
            }
        }
    }

    private var templatePage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Interview template")
                .font(.system(size: 26, weight: .heavy, design: design))
                .foregroundColor(textPrimary)
            ScrollView(.horizontal, showsIndicators: false) {
                Text(payload?.codeTemplate ?? "")
                    .font(.system(size: CardType.code, weight: .medium, design: .monospaced))
                    .foregroundColor(Color(red: 0.93, green: 0.96, blue: 1.0))
                    .fixedSize(horizontal: true, vertical: true)
                    .padding(16)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.07, green: 0.09, blue: 0.13)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent.opacity(0.35), lineWidth: 1))

            if let complexity = payload?.complexityNote, !complexity.isEmpty {
                complexityPill(complexity)
            }
        }
    }

    private var gotchasPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Gotchas")
                .font(.system(size: 26, weight: .heavy, design: design))
                .foregroundColor(textPrimary)
            ForEach(payload?.pitfalls ?? [], id: \.self) { pitfall in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.red)
                    FormattedMarkdownText(
                        rawText: pitfall,
                        font: .system(size: CardType.body + 1, weight: .medium),
                        baseFontSize: CardType.body + 1,
                        color: textPrimary,
                        lineSpacing: 4
                    )
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.red.opacity(0.09)))
            }
            if !pages.contains(.template), let complexity = payload?.complexityNote, !complexity.isEmpty {
                complexityPill(complexity)
            }
        }
    }

    private func complexityPill(_ text: String) -> some View {
        Label(text, systemImage: "gauge.with.needle.fill")
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule().fill(accent.opacity(0.14)))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func sectionLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 11, weight: .black, design: .monospaced))
            .foregroundColor(accent)
    }

    // MARK: Footer / navigation

    private var footer: some View {
        HStack(spacing: 10) {
            if page > 0 {
                Button(action: back) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(textPrimary)
                        .frame(width: 54, height: 54)
                        .background(RoundedRectangle(cornerRadius: 14).fill(panel))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Previous page")
            }

            Button(action: isLastPage ? practice : next) {
                HStack(spacing: 8) {
                    Text(isLastPage ? "Practice it" : "Next")
                    Image(systemName: isLastPage ? "bolt.fill" : "chevron.right")
                }
                .font(.system(size: CardType.option, weight: .bold))
                .foregroundColor(buttonText)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(RoundedRectangle(cornerRadius: 14).fill(accent))
            }
            .buttonStyle(.plain)
        }
    }

    private func next() {
        guard !isLastPage else { return }
        go(to: page + 1)
    }

    private func back() {
        guard page > 0 else { return }
        go(to: page - 1)
    }

    private func go(to idx: Int) {
        guard pages.indices.contains(idx), idx != page else { return }
        HapticManager.shared.selection()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) { page = idx }
    }

    private func practice() {
        HapticManager.shared.impact(.medium)
        if !gameEngine.isAnswered {
            gameEngine.absorbLesson(pattern: challenge.pattern ?? "General")
        }
        gameEngine.advanceToNextQuestion()
    }
}
