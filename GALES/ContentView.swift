import SwiftUI

struct ContentView: View {
    @StateObject private var gameEngine = GameEngine()
    @State private var isShowingSettings: Bool = false
    @AppStorage("theme_preference") private var themePreference: String = "auto"
    @Environment(\.colorScheme) private var systemColorScheme
    
    // Reels-style swipe state
    @State private var cardDragOffset: CGFloat = 0
    @State private var isTransitioning: Bool = false
    /// How far (pt) the user has pulled past the bottom of the card. Drives the swipe-to-next commit.
    @State private var overscroll: CGFloat = 0
    @State private var viewportHeight: CGFloat = 700
    @State private var scrollPosition = ScrollPosition(edge: .top)
    
    /// Pull distance past the bottom edge that commits a swipe to the next card.
    private let commitThreshold: CGFloat = 60
    
    /// Effective light mode — forced dark/light for zones and company surges
    private var isLightMode: Bool {
        if gameEngine.activeCompanySurge != .none {
            if gameEngine.activeCompanySurge.forcesDarkMode { return false }
            if gameEngine.activeCompanySurge.forcesLightMode { return true }
        }
        if gameEngine.currentZone.forcesDarkMode { return false }
        if themePreference == "light" { return true }
        if themePreference == "dark" { return false }
        return systemColorScheme == .light
    }
    
    /// Swipe progress (0 = resting, 1 = release will commit)
    private var dragProgress: CGFloat {
        guard canSwipeToNext else { return 0 }
        return min(1, overscroll / commitThreshold)
    }
    
    private var canSwipeToNext: Bool {
        // Offer cards need an explicit choice (take it / keep cooking), so they can't be swiped past.
        if gameEngine.currentChallenge?.isInterviewOffer == true { return false }
        return gameEngine.isAnswered
            || gameEngine.currentChallenge?.isLesson == true
            || gameEngine.currentChallenge?.isInterviewResult == true
            || gameEngine.currentChallenge?.isSessionSummary == true
            || gameEngine.currentChallenge == nil
    }
    
    var body: some View {
        ZStack {
            // Zone Metamorphic Background
            ZoneBackgroundView(
                zone: gameEngine.currentZone,
                companySurge: gameEngine.activeCompanySurge,
                isLightMode: isLightMode
            )
            
            VStack(spacing: 0) {
                // Top Header Bar
                HeaderView(
                    gameEngine: gameEngine,
                    isLightMode: isLightMode,
                    onOpenSettings: {
                        isShowingSettings = true
                    }
                )
                
                // Recruiter interest (or interview round tracker during an interview)
                RecruiterInterestBar(gameEngine: gameEngine, isLightMode: isLightMode)
                    .overlay(alignment: .top) {
                        // Zone up/down announcement, e.g. "Cloud zone reached · interviews now L4"
                        if let change = gameEngine.zoneChange {
                            Label(change.message, systemImage: change.isUp ? "arrow.up.forward.circle.fill" : "arrow.down.backward.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(change.isUp ? Color.green : Color.orange))
                                .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
                                .transition(.move(edge: .top).combined(with: .opacity))
                                .id(change.id)
                                .task(id: change.id) {
                                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        if gameEngine.zoneChange?.id == change.id { gameEngine.zoneChange = nil }
                                    }
                                }
                                .accessibilityAddTraits(.isStaticText)
                        }
                    }
                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: gameEngine.zoneChange)
                    .zIndex(2)
                
                // Main content area. Swiping up anywhere scrolls the card; pulling past its bottom edge
                // (or flicking up on a card that fits the screen) and releasing moves to the next card.
                ZStack(alignment: .bottom) {
                    ScrollView(showsIndicators: false) {
                        ChallengeCardView(
                            gameEngine: gameEngine,
                            isLightMode: isLightMode,
                            minHeight: max(0, viewportHeight - cardTopPadding - cardBottomPadding)
                        )
                        .id(gameEngine.currentChallenge?.id ?? "loading")
                        .padding(.horizontal, 18)
                        .padding(.top, cardTopPadding)
                        .padding(.bottom, cardBottomPadding)
                    }
                    .scrollBounceBehavior(.always, axes: .vertical)
                    .scrollPosition($scrollPosition)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { newHeight in
                        viewportHeight = newHeight
                    }
                    .onScrollGeometryChange(for: CGFloat.self) { geo in
                        // Distance scrolled beyond the furthest resting offset (i.e. rubber-band past the bottom).
                        let maxRestingOffset = max(
                            -geo.contentInsets.top,
                            geo.contentSize.height + geo.contentInsets.bottom - geo.containerSize.height
                        )
                        return max(0, geo.contentOffset.y - maxRestingOffset)
                    } action: { _, newValue in
                        let crossedThreshold = overscroll < commitThreshold && newValue >= commitThreshold
                        overscroll = newValue
                        if crossedThreshold && canSwipeToNext && !isTransitioning {
                            HapticManager.shared.selection()
                        }
                    }
                    .onScrollPhaseChange { oldPhase, newPhase in
                        // Commit on finger lift if the pull went far enough.
                        guard oldPhase == .interacting, newPhase != .interacting else { return }
                        if overscroll >= commitThreshold && canSwipeToNext && !isTransitioning {
                            commitReelsSwipe()
                        }
                    }
                    .offset(y: cardDragOffset)
                    .onChange(of: gameEngine.currentChallenge?.id) { _, _ in
                        scrollPosition.scrollTo(edge: .top)
                    }
                    
                    // Bottom swipe hint (tap also advances)
                    // Lessons have their own Next / Practice buttons; swiping up still skips them.
                    if canSwipeToNext && !isTransitioning && gameEngine.currentChallenge?.isLesson != true {
                        swipeHintView
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView(gameEngine: gameEngine)
        }
        .preferredColorScheme(
            gameEngine.currentZone.forcesDarkMode ? .dark :
            (themePreference == "light" ? .light : (themePreference == "dark" ? .dark : nil))
        )
    }
    
    private var cardTopPadding: CGFloat { 8 }
    private var cardBottomPadding: CGFloat { 88 }
    
    private func commitReelsSwipe() {
        // If current card is a lesson that wasn't tapped yet, absorb it now so reinforcement practice is queued
        if gameEngine.currentChallenge?.isLesson == true && !gameEngine.isAnswered {
            gameEngine.absorbLesson(pattern: gameEngine.currentChallenge?.pattern ?? "General")
        }
        
        isTransitioning = true
        HapticManager.shared.swipeCommit()
        
        // Fly current card off the top of the screen
        withAnimation(.easeIn(duration: 0.22)) {
            cardDragOffset = -viewportHeight
        }
        
        // After card leaves, load next and animate in from bottom
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.none) {
                if gameEngine.currentChallenge == nil {
                    if gameEngine.isNextChallengeReady {
                        gameEngine.commitPendingChallenge()
                    } else {
                        AnalogyManager.shared.rotateNextAnalogy()
                    }
                } else {
                    gameEngine.advanceToNextQuestion()
                }
                cardDragOffset = viewportHeight * 0.35
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.80)) {
                    cardDragOffset = 0
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    isTransitioning = false
                }
            }
        }
    }
    
    // MARK: - Swipe Hint View
    
    private var swipeHintView: some View {
        let isArmed = dragProgress >= 1
        return VStack(spacing: 4) {
            Image(systemName: isArmed ? "arrow.up.circle.fill" : "chevron.compact.up")
                .font(.system(size: isArmed ? 26 : 28, weight: .black))
                .foregroundColor(swipeHintColor.opacity(0.7 + dragProgress * 0.3))
            
            Text(isArmed ? "RELEASE FOR NEXT" : swipeHintLabel)
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundColor(swipeHintColor.opacity(0.7 + dragProgress * 0.3))
                .kerning(1.8)
        }
        .offset(y: breathingOffset - dragProgress * 18)
        .scaleEffect(1 + dragProgress * 0.08)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isArmed)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        // The hint sits on top of the scroll view, so it needs its own swipe + tap handling.
        .gesture(
            DragGesture(minimumDistance: 12)
                .onEnded { value in
                    if (value.translation.height < -50 || value.predictedEndTranslation.height < -140) && !isTransitioning {
                        commitReelsSwipe()
                    }
                }
        )
        .onTapGesture {
            if !isTransitioning {
                commitReelsSwipe()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(gameEngine.currentChallenge?.isLesson == true ? "Start practice" : "Next question")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !isTransitioning { commitReelsSwipe() } }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }
    
    @State private var breathe = false
    
    private var breathingOffset: CGFloat {
        breathe ? -6 : 2
    }
    
    private var swipeHintColor: Color {
        if gameEngine.activeCompanySurge != .none {
            return gameEngine.activeCompanySurge.primaryColor
        }
        return gameEngine.currentZone.primaryColor(isLightMode: isLightMode)
    }
    
    private var swipeHintLabel: String {
        if gameEngine.currentChallenge?.isLesson == true {
            return "SWIPE UP TO PRACTICE"
        }
        if gameEngine.currentChallenge?.isInterviewResult == true {
            return "SWIPE TO CONTINUE"
        }
        if gameEngine.currentChallenge?.isSessionSummary == true {
            return "START NEXT SESSION"
        }
        if gameEngine.isInterviewActive {
            return gameEngine.isInterviewDecided ? "SEE RESULT" : "NEXT ROUND"
        }
        switch gameEngine.currentZone {
        case .terminal: return "$ NEXT"
        case .quant: return "EXECUTE"
        case .ai: return "NEXT QUERY"
        default: return "SWIPE UP"
        }
    }
}

#Preview {
    ContentView()
}
