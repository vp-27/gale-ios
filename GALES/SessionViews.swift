import SwiftUI

// MARK: - Session Summary Card

/// Shown after every 10 answered cards: score ring, streak, per-pattern results, progress toward the
/// next zone / offer, reviews coming up, and one concept card for the weakest pattern.
struct SessionSummaryCardView: View {
    let summary: SessionSummary
    var isLightMode: Bool

    @ObservedObject private var analogies = AnalogyManager.shared
    @State private var appeared = false
    @State private var conceptRevealed = false
    @State private var concept: AnalogyItem? = nil

    private var textPrimary: Color { isLightMode ? .black : .white }
    private var textSecondary: Color { isLightMode ? Color(white: 0.35) : Color(white: 0.72) }
    private var accuracy: Double { summary.total == 0 ? 0 : Double(summary.correct) / Double(summary.total) }
    private var accent: Color { accuracy >= 0.8 ? .green : (accuracy >= 0.5 ? .orange : .red) }

    private var headline: String {
        switch accuracy {
        case 0.9...: return "You're cooking"
        case 0.7..<0.9: return "Solid session"
        case 0.5..<0.7: return "Getting there"
        default: return "Tough one. That's how it sticks"
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            scoreRing

            VStack(spacing: 6) {
                Text(headline)
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(textPrimary)
                    .multilineTextAlignment(.center)
                streakLine
            }

            patternList

            VStack(alignment: .leading, spacing: 10) {
                ForEach(progressLines, id: \.text) { line in
                    Label(line.text, systemImage: line.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(line.color)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let concept {
                conceptCard(concept)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(isLightMode ? Color.white.opacity(0.85) : Color.black.opacity(0.5))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
        )
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(accent.opacity(0.45), lineWidth: 1.5))
        .onAppear {
            if concept == nil, let weak = summary.weakestPattern {
                concept = analogies.analogy(forPattern: weak)
            }
            withAnimation(.spring(response: 0.9, dampingFraction: 0.8).delay(0.15)) { appeared = true }
        }
    }

    // MARK: Pieces

    private var scoreRing: some View {
        ZStack {
            Circle().stroke(accent.opacity(0.18), lineWidth: 12)
            Circle()
                .trim(from: 0, to: appeared ? accuracy : 0)
                .stroke(accent, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(summary.correct)/\(summary.total)")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(textPrimary)
                Text("CORRECT")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(textSecondary)
            }
        }
        .frame(width: 128, height: 128)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(summary.correct) of \(summary.total) correct")
    }

    private var streakLine: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill").foregroundStyle(.orange)
            Text(summary.extendedStreak
                 ? (summary.streak == 1 ? "Streak started: day 1" : "Day \(summary.streak) streak")
                 : "Streak already safe today (day \(summary.streak))")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.orange)
        }
    }

    private var sortedPatterns: [(name: String, tally: SessionPatternTally)] {
        summary.patterns
            .map { (name: $0.key, tally: $0.value) }
            .sorted { $0.tally.total == $1.tally.total ? $0.name < $1.name : $0.tally.total > $1.tally.total }
    }

    private var patternList: some View {
        VStack(spacing: 10) {
            ForEach(sortedPatterns, id: \.name) { item in
                let ratio = Double(item.tally.correct) / Double(max(1, item.tally.total))
                let color: Color = ratio >= 0.8 ? .green : (ratio >= 0.5 ? .orange : .red)
                HStack(spacing: 10) {
                    Image(systemName: PatternCatalog.symbol(for: item.name))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(color)
                        .frame(width: 22)
                    Text(item.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    HStack(spacing: 3) {
                        ForEach(0..<item.tally.total, id: \.self) { idx in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(idx < item.tally.correct ? color : textSecondary.opacity(0.25))
                                .frame(width: 10, height: 10)
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(item.name): \(item.tally.correct) of \(item.tally.total)")
            }
        }
    }

    private struct ProgressLine { let icon: String; let text: String; let color: Color }

    private var progressLines: [ProgressLine] {
        var lines: [ProgressLine] = []
        let zoneAfter = ZoneType(rawValue: summary.zoneAfter) ?? .product
        if summary.zoneAfter > summary.zoneBefore {
            lines.append(.init(icon: "arrow.up.forward.circle.fill", text: "Reached the \(zoneAfter.title) zone", color: .green))
        } else if summary.zoneAfter < summary.zoneBefore {
            lines.append(.init(icon: "arrow.down.backward.circle", text: "Dropped back to \(zoneAfter.title) to rebuild", color: .orange))
        } else if summary.zoneAfter < 5, let next = ZoneType(rawValue: summary.zoneAfter + 1) {
            let need = ZoneMastery.required - summary.zoneMasteryCorrect
            lines.append(.init(icon: "chart.bar.fill",
                               text: need <= 0 ? "Ready for \(next.title)" : "Get \(need) more of your last \(ZoneMastery.window) right to reach \(next.title)",
                               color: textSecondary))
        }

        let delta = summary.interestAfter - summary.interestBefore
        if summary.interestAfter >= 100 {
            lines.append(.init(icon: "envelope.badge.fill", text: "Recruiter interest full. An offer is waiting", color: .orange))
        } else if summary.interestAfter >= 80 {
            lines.append(.init(icon: "envelope.badge.fill", text: "\(100 - summary.interestAfter)% from a guaranteed interview", color: .orange))
        } else if delta != 0 {
            lines.append(.init(icon: "envelope", text: "Recruiter interest \(delta > 0 ? "+" : "")\(delta)% (now \(summary.interestAfter)%)", color: delta > 0 ? .orange : textSecondary))
        }

        if summary.reviewsDueSoon > 0 {
            lines.append(.init(icon: "calendar.badge.clock",
                               text: "\(summary.reviewsDueSoon) review\(summary.reviewsDueSoon == 1 ? "" : "s") due tomorrow. Come back to lock them in",
                               color: .blue))
        }
        return lines
    }

    private func conceptCard(_ item: AnalogyItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CONCEPT TO REVISIT · \(item.tag)")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(accent)
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: PatternCatalog.symbol(for: summary.weakestPattern ?? item.tag))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.hook)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if conceptRevealed {
                        Text(item.explanation)
                            .font(.system(size: 15))
                            .foregroundStyle(textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Tap to reveal")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(accent)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(accent.opacity(0.08)))
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { conceptRevealed = true }
            analogies.markSeen(id: item.id)
        }
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Interviewer follow-up (think, then reveal)

struct FollowUpRevealView: View {
    let followUp: FollowUpPrompt
    let accent: Color
    let textPrimary: Color
    let textSecondary: Color
    @State private var revealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("INTERVIEWER FOLLOW-UP", systemImage: "person.wave.2.fill")
                .font(.system(size: CardType.label, weight: .black, design: .monospaced))
                .foregroundColor(accent)
            FormattedMarkdownText(rawText: followUp.narrative,
                                  font: .system(size: CardType.body, weight: .semibold),
                                  baseFontSize: CardType.body, color: textPrimary, lineSpacing: 4)
            if revealed {
                FormattedMarkdownText(rawText: followUp.answer,
                                      font: .system(size: CardType.body, weight: .medium),
                                      baseFontSize: CardType.body, color: textPrimary, lineSpacing: 4)
                if let more = followUp.explanation, !more.isEmpty {
                    FormattedMarkdownText(rawText: more,
                                          font: .system(size: CardType.body - 2),
                                          baseFontSize: CardType.body - 2, color: textSecondary, lineSpacing: 3)
                }
            } else {
                Label("Think of your answer, then tap", systemImage: "hand.tap.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(accent)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(accent.opacity(0.3), lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { revealed = true }
            HapticManager.shared.selection()
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(revealed ? "" : "Reveals a model answer")
    }
}
