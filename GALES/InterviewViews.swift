import SwiftUI

// MARK: - Recruiter Interest Bar / Interview Round Tracker

/// Thin full-width bar under the header.
/// Outside interviews it shows recruiter interest (fills toward a guaranteed offer at 100%).
/// During an interview it becomes a story-style segmented round tracker.
struct RecruiterInterestBar: View {
    @ObservedObject var gameEngine: GameEngine
    var isLightMode: Bool

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    // Answer feedback (Duolingo-style): floating +N% / −N%, envelope bounce, bar shake.
    @State private var shownInterest: Int? = nil
    @State private var lastDelta: Int = 0
    @State private var deltaToken: Int = 0
    @State private var bounceToken: Int = 0
    @State private var shakeOffset: CGFloat = 0

    private var zone: ZoneType { gameEngine.currentZone }
    private var surge: CompanySurge { gameEngine.activeCompanySurge }

    private var labelColor: Color {
        if surge != .none { return surge.surgeTextPrimary.opacity(0.85) }
        return zone.textSecondaryColor(isLightMode: isLightMode)
    }

    private var trackColor: Color {
        let base: Color = (surge != .none ? !surge.isLightSurge : !isLightMode) ? .white : .black
        return base.opacity(0.12)
    }

    var body: some View {
        Group {
            if gameEngine.isInterviewActive {
                interviewTracker
            } else {
                interestMeter
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 2)
        .padding(.bottom, 6)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }

    // MARK: Interest meter

    private var interest: Int { gameEngine.heatPercent }
    private var isHot: Bool { interest >= InterviewRules.earlyOfferThreshold }
    private var isFull: Bool { interest >= 100 }

    private var interestLabel: String {
        if isFull { return "OFFER READY" }
        if isHot { return "\(interest)% · HOT" }
        return "\(interest)%"
    }

    private var interestMeter: some View {
        HStack(spacing: 8) {
            Image(systemName: isHot ? "envelope.badge.fill" : "envelope")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isHot ? Color.orange : labelColor)
                .scaleEffect(isFull && pulse ? 1.15 : 1)
                .symbolEffect(.bounce, value: bounceToken)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(trackColor)

                    Capsule()
                        .fill(LinearGradient(colors: [.orange, isHot ? .red : .orange], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(interest > 0 ? 6 : 0, geo.size.width * CGFloat(interest) / 100))
                        .shadow(color: .orange.opacity(isFull ? (pulse ? 0.9 : 0.4) : (isHot ? 0.4 : 0)), radius: 6)
                        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: interest)

                    // 50% marker: where early offers become possible
                    Rectangle()
                        .fill(labelColor.opacity(0.5))
                        .frame(width: 1.5, height: 10)
                        .offset(x: geo.size.width * 0.5 - 0.75)
                    
                    // Floating change label at the end of the fill
                    if deltaToken > 0 {
                        FloatingDelta(delta: lastDelta)
                            .id(deltaToken)
                            .offset(x: min(geo.size.width - 34, max(0, geo.size.width * CGFloat(interest) / 100 - 14)), y: -14)
                    }
                }
            }
            .frame(height: 6)
            .offset(x: shakeOffset)

            Text(interestLabel)
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(isHot ? Color.orange : labelColor)
                .lineLimit(1)
                .fixedSize()
                .contentTransition(.numericText())
                .animation(.default, value: interest)
        }
        .frame(height: 18)
        .onAppear { shownInterest = interest }
        .onChange(of: interest) { _, newValue in
            defer { shownInterest = newValue }
            guard let old = shownInterest, newValue != old else { return }
            lastDelta = newValue - old
            deltaToken += 1
            guard !reduceMotion else { return }
            if lastDelta > 0 {
                bounceToken += 1
            } else {
                // Quick left-right shake on a loss
                withAnimation(.linear(duration: 0.06)) { shakeOffset = -5 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { withAnimation(.linear(duration: 0.06)) { shakeOffset = 5 } }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { withAnimation(.linear(duration: 0.06)) { shakeOffset = -3 } }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) { shakeOffset = 0 } }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Recruiter interest")
        .accessibilityValue(isFull ? "Full. Offer ready" : "\(interest) percent")
    }

    // MARK: Interview round tracker

    private var interviewTracker: some View {
        let rounds = max(1, gameEngine.interviewTotalRounds)
        let results = gameEngine.interviewRoundResults
        let current = gameEngine.currentInterviewRound
        let accent = surge.primaryColor

        return HStack(spacing: 8) {
            Text("\(surge.companyName.uppercased()) INTERVIEW")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(labelColor)
                .lineLimit(1)
                .fixedSize()

            HStack(spacing: 4) {
                ForEach(0..<rounds, id: \.self) { idx in
                    Capsule()
                        .fill(segmentColor(idx: idx, results: results, current: current, accent: accent))
                        .frame(height: 6)
                        .opacity(idx == current - 1 && idx >= results.count ? (pulse ? 1 : 0.55) : 1)
                }
            }

            Text("\(current)/\(rounds)")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(labelColor)
                .fixedSize()
        }
        .frame(height: 18)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(surge.companyName) interview")
        .accessibilityValue("Round \(current) of \(rounds)")
    }

    private func segmentColor(idx: Int, results: [Bool], current: Int, accent: Color) -> Color {
        if idx < results.count { return results[idx] ? .green : .red }
        if idx == current - 1 { return accent }
        return trackColor
    }
}

// MARK: - Shared card chrome

private struct InterviewCardChrome<Content: View>: View {
    let accent: Color
    let isLightMode: Bool
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 18) { content }
            .padding(.horizontal, 22)
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 26)
                    .fill(isLightMode ? Color.white.opacity(0.85) : Color.black.opacity(0.55))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
            )
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(accent.opacity(0.55), lineWidth: 1.5))
            .shadow(color: accent.opacity(0.25), radius: 24, y: 8)
    }
}

private struct CompanyMark: View {
    let surge: CompanySurge
    var size: CGFloat = 76

    var body: some View {
        ZStack {
            Circle().fill(surge.primaryColor.opacity(0.18))
            Circle().stroke(surge.primaryColor.opacity(0.6), lineWidth: 2)
            if let logo = surge.logoImageName {
                Image(logo)
                    .resizable()
                    .renderingMode(.template)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size * 0.42, height: size * 0.42)
                    .foregroundStyle(surge.primaryColor)
            } else {
                Image(systemName: surge.badgeIcon)
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundStyle(surge.primaryColor)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct InfoChip: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .black, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(color.opacity(0.14)))
            .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 1))
    }
}

// MARK: - Offer Card

struct InterviewOfferCardView: View {
    @ObservedObject var gameEngine: GameEngine
    let offer: InterviewOffer
    var isLightMode: Bool

    private var surge: CompanySurge { offer.surge }
    private var textPrimary: Color { isLightMode ? .black : .white }
    private var textSecondary: Color { isLightMode ? Color(white: 0.35) : Color(white: 0.72) }

    private var needed: Int { InterviewRules.roundsNeededToPass(offer.rounds) }
    private var offerLevel: CareerLevel { CareerLevel.forZone(gameEngine.currentZone) }

    private var rulesText: String {
        let roundsText = offer.rounds == 1 ? "1 round" : "\(offer.rounds) rounds"
        let passText = needed == offer.rounds ? "Get every round right" : "Get \(needed) of \(offer.rounds) right"
        return "\(roundsText). \(passText) to land it. Fail and recruiter interest drops to \(InterviewRules.failInterestFloor)%."
    }

    private var keepCookingCaption: String {
        if gameEngine.offerDeclines >= 2 || surge.tier >= 3 {
            return "Recruiter interest stays. Offers come back in a few cards."
        }
        let tierName = gameEngine.nextOfferMinimumTier >= 3 ? "a top-tier company" : "big tech or better"
        return "Interest stays. Next offer will be from \(tierName)."
    }

    var body: some View {
        InterviewCardChrome(accent: surge.primaryColor, isLightMode: isLightMode) {
            Label(offer.isEarly ? "EARLY RECRUITER MESSAGE" : "RECRUITER MESSAGE", systemImage: "envelope.badge.fill")
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundStyle(surge.primaryColor)

            CompanyMark(surge: surge)

            VStack(spacing: 8) {
                Text("\(surge.companyName) wants to interview you")
                    .font(.system(size: 26, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(rulesText)
                    .font(.system(size: CardType.body))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                InfoChip(text: surge.tierLabel, color: surge.primaryColor)
                InfoChip(text: offer.rounds == 1 ? "1 ROUND" : "\(offer.rounds) ROUNDS", color: textSecondary)
                InfoChip(text: "\(offerLevel.code) · ~\(Career.formatComp(Career.totalCompK(for: surge, level: offerLevel)))", color: .green)
            }

            VStack(spacing: 10) {
                Button {
                    gameEngine.acceptOffer()
                } label: {
                    Text("Take the interview")
                        .font(.system(size: CardType.option, weight: .bold))
                        .foregroundStyle(surge.isLightSurge ? Color.black : Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 14).fill(surge.primaryColor))
                }
                .buttonStyle(.plain)

                Button {
                    gameEngine.declineOffer()
                } label: {
                    VStack(spacing: 3) {
                        Text("Keep cooking")
                            .font(.system(size: CardType.option, weight: .bold))
                            .foregroundStyle(textPrimary)
                        Text(keepCookingCaption)
                            .font(.system(size: 12))
                            .foregroundStyle(textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).stroke(textSecondary.opacity(0.4), lineWidth: 1.5))
                    .contentShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
    }
}

// MARK: - Result Card

struct InterviewResultCardView: View {
    let result: InterviewResult
    let interviewsPassed: Int
    var isLightMode: Bool

    @State private var appeared = false

    private var surge: CompanySurge { result.surge }
    private var textPrimary: Color { isLightMode ? .black : .white }
    private var textSecondary: Color { isLightMode ? Color(white: 0.35) : Color(white: 0.72) }
    private var accent: Color { result.passed ? .green : .red }

    var body: some View {
        InterviewCardChrome(accent: accent, isLightMode: isLightMode) {
            Image(systemName: result.passed ? "checkmark.seal.fill" : "xmark.seal.fill")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(accent)
                .scaleEffect(appeared ? 1 : 0.4)
                .opacity(appeared ? 1 : 0)
                .accessibilityHidden(true)

            VStack(spacing: 8) {
                Text(result.passed ? "Offer from \(surge.companyName)!" : "\(surge.companyName) passed this time")
                    .font(.system(size: 26, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(summaryText)
                    .font(.system(size: CardType.body))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Round-by-round outcome
            HStack(spacing: 12) {
                ForEach(0..<result.totalRounds, id: \.self) { idx in
                    VStack(spacing: 6) {
                        roundIcon(idx: idx)
                        Text("R\(idx + 1)")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(textSecondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Round \(idx + 1): \(roundDescription(idx: idx))")
                }
            }

            VStack(spacing: 8) {
                if result.passed {
                    if let offer = result.offer {
                        Text("\(offer.level.title) \(offer.level.code) · \(offer.formattedComp)")
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundStyle(.green)
                        rewardRow(icon: "briefcase.fill",
                                  text: result.isNewBest == true ? "New best offer. Your title is now \(offer.level.title)" : "Your best offer is still higher",
                                  color: surge.primaryColor)
                    }
                    rewardRow(icon: "checkmark.seal", text: interviewsPassed == 1 ? "First offer landed" : "\(interviewsPassed) offers landed", color: textSecondary)
                    rewardRow(icon: "envelope", text: "Recruiter interest reset to 0%", color: textSecondary)
                } else {
                    rewardRow(icon: "envelope", text: "Recruiter interest dropped to \(result.interestAfter)%", color: .orange)
                    rewardRow(icon: "arrow.triangle.2.circlepath", text: "Missed rounds come back for review", color: textSecondary)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.1)) { appeared = true }
        }
    }

    private var summaryText: String {
        let wins = result.roundResults.filter { $0 }.count
        let played = result.roundResults.count
        if result.passed {
            return "You cleared \(wins) of \(result.totalRounds) rounds."
        }
        if played < result.totalRounds {
            return "The loop ended after round \(played). Keep cooking and they'll be back."
        }
        return "You cleared \(wins) of \(result.totalRounds) rounds. Keep cooking and they'll be back."
    }

    private func roundIcon(idx: Int) -> some View {
        let played = idx < result.roundResults.count
        let won = played && result.roundResults[idx]
        let symbol = played ? (won ? "checkmark.circle.fill" : "xmark.circle.fill") : "minus.circle"
        let color: Color = played ? (won ? .green : .red) : textSecondary.opacity(0.6)
        return Image(systemName: symbol)
            .font(.system(size: 30, weight: .semibold))
            .foregroundStyle(color)
    }

    private func roundDescription(idx: Int) -> String {
        guard idx < result.roundResults.count else { return "not played" }
        return result.roundResults[idx] ? "passed" : "missed"
    }

    private func rewardRow(icon: String, text: String, color: Color) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(color)
    }
}

/// "+5%" / "−10%" that rises and fades above the recruiter bar.
private struct FloatingDelta: View {
    let delta: Int
    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(delta > 0 ? "+\(delta)%" : "−\(abs(delta))%")
            .font(.system(size: 11, weight: .black, design: .rounded))
            .foregroundStyle(delta > 0 ? Color.orange : Color.red)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Capsule().fill(.thinMaterial))
            .offset(y: animate && !reduceMotion ? -10 : 0)
            .opacity(animate ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 1.1).delay(0.35)) { animate = true }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
