import Foundation
import Combine
import SwiftUI

struct PatternStat: Identifiable, Codable {
    var id = UUID()
    let name: String
    var totalAnswered: Int
    var correctCount: Int
    var accuracy: Int {
        totalAnswered == 0 ? 0 : Int((Double(correctCount) / Double(totalAnswered)) * 100.0)
    }
    var isUnexplored: Bool {
        totalAnswered == 0
    }
    var isNeedsWork: Bool {
        totalAnswered > 0 && accuracy < 60
    }
    var isHighMastery: Bool {
        totalAnswered > 0 && accuracy >= 75
    }
    
    enum CodingKeys: String, CodingKey {
        case name, totalAnswered, correctCount
    }
}

struct SavedGameState: Codable {
    /// Bump when the saved shape changes in a non-backward-compatible way. nil = pre-versioning saves.
    var schemaVersion: Int?
    var elo: Int
    var streak: Int
    var currentZoneIndex: Int
    var totalQuestionsAnswered: Int
    var lastPlayedDateStr: String?
    var patternStats: [SavedPatternStat]
    var heatPercent: Int?
    var isRusty: Bool?
    var activeCompanySurgeRaw: String?
    var seenSurgeQuestionIds: [String]?
    var seenStandardQuestionIds: [String]?
    /// Legacy (pre-v2) missed-question queue; migrated into `reviews`.
    var retryQueue: [String]?
    var cachedRecentQuestions: [Challenge]?
    var consecutiveWrongPerPattern: [String: Int]?
    var patternsInReinforcement: [String]?
    var cachedMasterclasses: [Challenge]?
    var lastLessonQuestionIndex: Int?
    // Interview loop (schema v1+, all optional for older saves)
    var interviewTotalRounds: Int?
    var interviewRoundResults: [Bool]?
    var interviewQuestionIds: [String]?
    var pendingOffer: InterviewOffer?
    var pendingInterviewResult: InterviewResult?
    var offerDeclines: Int?
    var offerCooldown: Int?
    var interviewsPassed: Int?
    // Progression (schema v2+)
    var zoneRecentResults: [Bool]?
    var bestOffer: CareerOffer?
    var reviews: [ReviewItem]?
    var lastStreakDateStr: String?
    var sessionTotal: Int?
    var sessionCorrect: Int?
    var sessionPatterns: [String: SessionPatternTally]?
    var sessionStartInterest: Int?
    var sessionStartZone: Int?
    var pendingSessionSummary: SessionSummary?
    var streakDays: [String]?
    var offerHistory: [CareerOffer]?
}

struct SavedPatternStat: Codable {
    let name: String
    let totalAnswered: Int
    let correctCount: Int
}

final class GameEngine: ObservableObject {
    private var lastPlayedDateStr: String? = nil
    
    @Published var currentZoneIndex: Int = 0
    @Published var currentZone: ZoneType = .product
    @Published var currentChallenge: Challenge?
    @Published var streak: Int = 0
    @Published var elo: Int = 1000
    @Published var sweTitle: String = "Intern"
    @Published var sweTC: String = ""
    @Published var heatPercent: Int = 0
    @Published var isRusty: Bool = false
    @Published var consecutiveCorrectToClearRust: Int = 0
    @Published var activeCompanySurge: CompanySurge = .none
    @Published var seenSurgeQuestionIds: Set<String> = []
    @Published var seenStandardQuestionIds: Set<String> = []
    /// Spaced-repetition schedule for missed questions.
    @Published var reviews: [ReviewItem] = []
    @Published var cachedQuestionsById: [String: Challenge] = [:]
    @Published var cachedMasterclassesByPattern: [String: Challenge] = [:]
    @Published var preloadedMasterclassesByPattern: [String: Challenge] = [:]
    @Published var lastLessonQuestionIndex: Int = -10
    @Published var consecutiveWrongPerPattern: [String: Int] = [:]
    @Published var patternsInReinforcement: Set<String> = []
    @Published var statusMessage: String = "Initializing..."
    
    // Interview loop state (see InterviewLoop.swift)
    /// Rounds in the active interview (0 = no interview running).
    @Published var interviewTotalRounds: Int = 0
    /// Per-round outcomes of the active interview so far.
    @Published var interviewRoundResults: [Bool] = []
    /// Question ids already used in the active interview (no repeats within one loop).
    private var interviewQuestionIds: Set<String> = []
    /// Offer waiting for the player's decision (shown as an offer card).
    @Published var pendingOffer: InterviewOffer? = nil
    /// Finished interview waiting to be shown as a result card.
    @Published var pendingInterviewResult: InterviewResult? = nil
    /// Offers declined in a row; raises the minimum tier of the next offer.
    @Published var offerDeclines: Int = 0
    /// Cards left before another offer may appear.
    @Published var offerCooldown: Int = 0
    @Published var interviewsPassed: Int = 0
    
    var isInterviewActive: Bool { activeCompanySurge != .none }
    /// The active interview has been decided (passed or failed); the next card is the result.
    var isInterviewDecided: Bool { pendingInterviewResult != nil }
    /// 1-based round currently being played.
    var currentInterviewRound: Int { min(interviewTotalRounds, interviewRoundResults.count + (isInterviewDecided ? 0 : 1)) }
    
    // Core Answer State
    @Published var isAnswered: Bool = false
    @Published var isCorrect: Bool = false
    /// Short answer couldn't be graded automatically (no key / AI failure); waiting for the player's one-time self-grade.
    @Published var isAwaitingSelfGrade: Bool = false
    @Published var totalQuestionsAnswered: Int = 0
    /// Recent answers in the current zone (newest last) for mastery-based advance/demotion.
    @Published var zoneRecentResults: [Bool] = []
    /// Best offer landed so far; drives the title + pay in the header.
    @Published var bestOffer: CareerOffer? = nil
    private var lastStreakDateStr: String? = nil
    
    // Session (10 answered cards -> summary card)
    @Published var sessionTotal: Int = 0
    @Published var sessionCorrect: Int = 0
    private var sessionPatterns: [String: SessionPatternTally] = [:]
    private var sessionStartInterest: Int = 0
    private var sessionStartZone: Int = 0
    @Published var pendingSessionSummary: SessionSummary? = nil
    @Published var shownSessionSummary: SessionSummary? = nil
    /// Days ("yyyy-MM-dd") on which a session was finished; last 30 kept.
    @Published var streakDays: [String] = []
    /// Every offer landed, newest last.
    @Published var offerHistory: [CareerOffer] = []
    /// Set when the zone changes so the UI can announce it (cleared by the UI).
    @Published var zoneChange: ZoneChange? = nil
    
    /// Correct answers in the mastery window (drives the zone progress dots).
    var zoneMasteryCorrect: Int { min(ZoneMastery.required, ZoneMastery.correctInWindow(zoneRecentResults)) }
    var hasPlayedSessionToday: Bool { lastStreakDateStr == Self.dayString(Date()) }
    
    /// Header career chip, e.g. "Google L4 · $270k" or "Intern".
    var careerChipText: String {
        guard let offer = bestOffer else { return "Intern" }
        return "\(offer.surge.companyName) \(offer.level.code) · \(offer.formattedComp)"
    }
    
    static func dayString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    @Published var apiKeyHealth: APIKeyHealth = .notTested
    
    // Multi-part Question State
    @Published var currentPartIndex: Int = 0
    @Published var partAnswersCorrect: [Int: Bool] = [:]
    
    // Answer Type Specific Selections
    @Published var selectedOptionIndex: Int? = nil
    @Published var selectedTokenIndex: Int? = nil
    @Published var complexitySliderValue: Double = 0
    @Published var complexitySliderChanged: Bool = false
    @Published var selectedBugLineIndex: Int? = nil
    @Published var shortAnswerInput: String = ""
    
    // AI Integration State
    @Published var isEvaluatingAI: Bool = false
    @Published var aiFeedback: String? = nil
    @Published var aiEvalFailed: Bool = false
    @Published var isAnalyzingChoiceAI: Bool = false
    @Published var aiChoiceAnalysis: String? = nil
    @Published var isContestingAnswer: Bool = false
    @Published var isSubmittingAppealAI: Bool = false
    @Published var appealStatusMessage: String? = nil
    @Published var wasContestedCreditAwarded: Bool = false
    
    static let defaultPatternStats: [PatternStat] = [
        PatternStat(name: "Hash Map", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Two Pointers", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Sliding Window", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Binary Search", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Stack / Queue", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Linked List", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Tree Traversal", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Trie", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Graph BFS / DFS", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Union Find", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Topological Sort", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Dynamic Programming", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Greedy", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Sorting", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Heap / Priority Queue", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Backtracking", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Divide & Conquer", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Bit Manipulation", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Intervals", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "Math & Geometry", totalAnswered: 0, correctCount: 0),
        PatternStat(name: "System Design", totalAnswered: 0, correctCount: 0)
    ]
    
    // Real Pattern Skill Matrix State
    @Published var patternStats: [PatternStat] = GameEngine.defaultPatternStats
    
    enum APIKeyHealth {
        case healthy
        case unhealthy
        case notTested
        case testing
    }
    
    init() {
        loadStateFromUserDefaults()
        checkAndUpdateDailyStreak()
        updateSWEStats()
        #if DEBUG
        applyDebugLaunchOverrides()
        #endif
        loadNextChallenge(isImmediate: true)
    }
    
    #if DEBUG
    /// Debug-only: `-debugZone 3 -debugSurge google -debugQuestionType bug_hunt` launch arguments
    /// jump straight to a zone/surge/question type (used for simulator screenshots / UI review).
    private func applyDebugLaunchOverrides() {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "debugFreshPlayer") {
            totalQuestionsAnswered = 0
            seenStandardQuestionIds.removeAll()
            defaults.removeObject(forKey: Self.seenBigOPrimerKey)
            defaults.removeObject(forKey: TermGlossary.countsKey)
        }
        if defaults.object(forKey: "debugSessionProgress") != nil {
            sessionTotal = defaults.integer(forKey: "debugSessionProgress")
        }
        if defaults.bool(forKey: "debugZoneToast") {
            zoneChange = ZoneChange(from: 1, to: 2)
        }
        if defaults.object(forKey: "debugZone") != nil, let zone = ZoneType(rawValue: defaults.integer(forKey: "debugZone")) {
            currentZoneIndex = zone.rawValue
            currentZone = zone
        }
        if let raw = defaults.string(forKey: "debugSurge") {
            activeCompanySurge = CompanySurge(rawValue: raw) ?? .none
            seenSurgeQuestionIds.removeAll()
            pendingOffer = nil
            pendingInterviewResult = nil
            interviewRoundResults = []
            interviewQuestionIds = []
            interviewTotalRounds = activeCompanySurge == .none ? 0 : defaults.integer(forKey: "debugRounds").clamped(1, InterviewRules.maxRounds)
        }
        if defaults.object(forKey: "debugHeat") != nil {
            heatPercent = defaults.integer(forKey: "debugHeat").clamped(0, 100)
            offerCooldown = 0
        }
        if let outcome = defaults.string(forKey: "debugInterviewResult") {
            // Simulate finishing a 3-round Google loop in the current zone.
            activeCompanySurge = .google
            interviewTotalRounds = 3
            interviewRoundResults = outcome == "pass" ? [true, false] : [true, false]
            recordInterviewRound(correct: outcome == "pass")
        }
        debugQuestionType = defaults.string(forKey: "debugQuestionType")
        if debugQuestionType != nil { seenStandardQuestionIds.removeAll() }
        if defaults.bool(forKey: "debugSessionSummary") {
            sessionTotal = SessionRules.length
            sessionCorrect = 7
            sessionPatterns = [
                "Hash Map": SessionPatternTally(correct: 3, total: 3),
                "Sliding Window": SessionPatternTally(correct: 1, total: 3),
                "Two Pointers": SessionPatternTally(correct: 2, total: 2),
                "Binary Search": SessionPatternTally(correct: 1, total: 2)
            ]
            sessionStartInterest = max(0, heatPercent - 25)
            sessionStartZone = currentZoneIndex
            pendingSessionSummary = nil
        }
    }
    private var debugQuestionType: String?
    private var debugLessonPattern: String? = UserDefaults.standard.string(forKey: "debugLesson")
    #endif
    
    func resetAllProgressExceptApiKey() {
        UserDefaults.standard.removeObject(forKey: Self.seenBigOPrimerKey)
        UserDefaults.standard.removeObject(forKey: TermGlossary.countsKey)
        elo = 1000
        streak = 0
        lastStreakDateStr = nil
        currentZoneIndex = 0
        currentZone = .product
        zoneRecentResults = []
        bestOffer = nil
        offerHistory = []
        streakDays = []
        reviews = []
        resetSessionCounters()
        pendingSessionSummary = nil
        totalQuestionsAnswered = 0
        lastPlayedDateStr = nil
        heatPercent = 0
        isRusty = false
        consecutiveCorrectToClearRust = 0
        activeCompanySurge = .none
        interviewTotalRounds = 0
        interviewRoundResults = []
        interviewQuestionIds = []
        pendingOffer = nil
        pendingInterviewResult = nil
        offerDeclines = 0
        offerCooldown = 0
        interviewsPassed = 0
        seenSurgeQuestionIds.removeAll()
        seenStandardQuestionIds.removeAll()
        cachedQuestionsById.removeAll()
        cachedMasterclassesByPattern.removeAll()
        preloadedMasterclassesByPattern.removeAll()
        lastLessonQuestionIndex = -10
        consecutiveWrongPerPattern.removeAll()
        patternsInReinforcement.removeAll()
        preloadedAIChallenges.removeAll()
        isPreloadingAIQuestion = false
        statusMessage = "All progress reset."
        
        patternStats = GameEngine.defaultPatternStats
        
        saveStateToUserDefaults()
        updateSWEStats()
        resetQuestionState()
        loadNextChallenge(isImmediate: true)
    }
    
    // MARK: - Local Memory Persistence (UserDefaults)
    
    private let storageKey = "gales_engine_saved_state"
    private static let currentSchemaVersion = 2
    static let seenBigOPrimerKey = "gales_seen_big_o_primer"
    /// First-session order for new players: one concept at a time, nothing that needs AI grading.
    static let onboardingSequence = ["z0_hm_e1", "z0_sq_e4", "z0_tp_e1", "z0_hm_e8", "z0_sq_e2",
                                     "z0_hm_e5", "z0_tp_e4", "z0_bs_e1", "z0_sw_e2", "z0_hm_e3"]
    
    func saveStateToUserDefaults() {
        let savedPatterns = patternStats.map { SavedPatternStat(name: $0.name, totalAnswered: $0.totalAnswered, correctCount: $0.correctCount) }
        let recentChallenges = Array(cachedQuestionsById.values.prefix(50))
        let masterclasses = Array(cachedMasterclassesByPattern.values.prefix(30))
        let state = SavedGameState(
            schemaVersion: GameEngine.currentSchemaVersion,
            elo: elo,
            streak: streak,
            currentZoneIndex: currentZoneIndex,
            totalQuestionsAnswered: totalQuestionsAnswered,
            lastPlayedDateStr: lastPlayedDateStr,
            patternStats: savedPatterns,
            heatPercent: heatPercent,
            isRusty: isRusty,
            activeCompanySurgeRaw: activeCompanySurge.rawValue,
            seenSurgeQuestionIds: Array(seenSurgeQuestionIds),
            seenStandardQuestionIds: Array(seenStandardQuestionIds),
            retryQueue: nil,
            cachedRecentQuestions: recentChallenges,
            consecutiveWrongPerPattern: consecutiveWrongPerPattern,
            patternsInReinforcement: Array(patternsInReinforcement),
            cachedMasterclasses: masterclasses,
            lastLessonQuestionIndex: lastLessonQuestionIndex,
            interviewTotalRounds: interviewTotalRounds,
            interviewRoundResults: interviewRoundResults,
            interviewQuestionIds: Array(interviewQuestionIds),
            pendingOffer: pendingOffer,
            pendingInterviewResult: pendingInterviewResult,
            offerDeclines: offerDeclines,
            offerCooldown: offerCooldown,
            interviewsPassed: interviewsPassed,
            zoneRecentResults: zoneRecentResults,
            bestOffer: bestOffer,
            reviews: reviews,
            lastStreakDateStr: lastStreakDateStr,
            sessionTotal: sessionTotal,
            sessionCorrect: sessionCorrect,
            sessionPatterns: sessionPatterns,
            sessionStartInterest: sessionStartInterest,
            sessionStartZone: sessionStartZone,
            pendingSessionSummary: pendingSessionSummary,
            streakDays: streakDays,
            offerHistory: offerHistory
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
    
    private func loadStateFromUserDefaults() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        guard let state = try? JSONDecoder().decode(SavedGameState.self, from: data) else {
            // Don't silently lose progress: keep the undecodable blob so a future migration can recover it.
            UserDefaults.standard.set(data, forKey: storageKey + "_unreadable_backup")
            return
        }
        
        self.elo = state.elo
        self.streak = state.streak
        self.currentZoneIndex = state.currentZoneIndex
        self.currentZone = ZoneType(rawValue: state.currentZoneIndex) ?? .product
        self.totalQuestionsAnswered = state.totalQuestionsAnswered
        self.lastPlayedDateStr = state.lastPlayedDateStr
        self.heatPercent = state.heatPercent ?? 0
        self.isRusty = state.isRusty ?? false
        self.lastLessonQuestionIndex = state.lastLessonQuestionIndex ?? -10
        if let surgeRaw = state.activeCompanySurgeRaw {
            self.activeCompanySurge = CompanySurge(rawValue: surgeRaw) ?? .none
        }
        if let seenIds = state.seenSurgeQuestionIds {
            self.seenSurgeQuestionIds = Set(seenIds)
        }
        if let seenStdIds = state.seenStandardQuestionIds {
            self.seenStandardQuestionIds = Set(seenStdIds)
        }
        self.reviews = state.reviews ?? []
        // Migrate the old retry queue: everything comes back as a near-term review.
        for id in state.retryQueue ?? [] where !reviews.contains(where: { $0.questionId == id }) {
            reviews.append(ReviewItem(questionId: id, stage: 0, dueAfterAnswerCount: state.totalQuestionsAnswered, dueDate: nil))
        }
        if let recents = state.cachedRecentQuestions {
            for c in recents {
                self.cachedQuestionsById[c.id] = c
            }
        }
        if let masterclasses = state.cachedMasterclasses {
            // Curated lessons ("lesson_*") always come fresh from CuratedLessonBank, not old saved copies.
            for m in masterclasses where !m.id.hasPrefix("lesson_") {
                if let p = m.pattern {
                    self.cachedMasterclassesByPattern[p.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)] = m
                }
                self.cachedQuestionsById[m.id] = m
            }
        }
        if let wrongMap = state.consecutiveWrongPerPattern {
            self.consecutiveWrongPerPattern = wrongMap
        }
        if let inReinf = state.patternsInReinforcement {
            self.patternsInReinforcement = Set(inReinf)
        }
        self.interviewTotalRounds = state.interviewTotalRounds ?? 0
        self.interviewRoundResults = state.interviewRoundResults ?? []
        self.interviewQuestionIds = Set(state.interviewQuestionIds ?? [])
        self.pendingOffer = state.pendingOffer
        self.pendingInterviewResult = state.pendingInterviewResult
        self.offerDeclines = state.offerDeclines ?? 0
        self.offerCooldown = state.offerCooldown ?? 0
        self.interviewsPassed = state.interviewsPassed ?? 0
        self.zoneRecentResults = state.zoneRecentResults ?? []
        self.bestOffer = state.bestOffer
        // Pre-v2 saves counted a streak day on app open; carry that over as the last streak day.
        self.lastStreakDateStr = state.lastStreakDateStr ?? (state.streak > 0 ? state.lastPlayedDateStr : nil)
        self.sessionTotal = state.sessionTotal ?? 0
        self.sessionCorrect = state.sessionCorrect ?? 0
        self.sessionPatterns = state.sessionPatterns ?? [:]
        self.sessionStartInterest = state.sessionStartInterest ?? state.heatPercent ?? 0
        self.sessionStartZone = state.sessionStartZone ?? state.currentZoneIndex
        self.pendingSessionSummary = state.pendingSessionSummary
        self.streakDays = state.streakDays ?? (lastStreakDateStr.map { [$0] } ?? [])
        self.offerHistory = state.offerHistory ?? (state.bestOffer.map { [$0] } ?? [])
        // Saves from before the interview loop could hold an active "surge" with no round count.
        if activeCompanySurge != .none && interviewTotalRounds == 0 {
            interviewTotalRounds = 1
        }
        
        for saved in state.patternStats {
            if let idx = patternStats.firstIndex(where: { $0.name == saved.name }) {
                patternStats[idx].totalAnswered = saved.totalAnswered
                patternStats[idx].correctCount = saved.correctCount
            }
        }
    }
    
    private func checkAndUpdateDailyStreak() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayStr = formatter.string(from: Date())
        
        // Streak breaks if the last finished session was before yesterday.
        if let lastStreak = lastStreakDateStr,
           let lastStreakDate = formatter.date(from: lastStreak),
           let gap = Calendar.current.dateComponents([.day], from: lastStreakDate, to: formatter.date(from: todayStr) ?? Date()).day,
           gap > 1 {
            streak = 0
        }
        
        guard let lastDateStr = lastPlayedDateStr else {
            lastPlayedDateStr = todayStr
            saveStateToUserDefaults()
            return
        }
        
        if lastDateStr == todayStr {
            return
        }
        
        if let lastDate = formatter.date(from: lastDateStr),
           let diffDays = Calendar.current.dateComponents([.day], from: lastDate, to: Date()).day {
            if diffDays > 1 {
                isRusty = true
                consecutiveCorrectToClearRust = 0
                let missedDays = diffDays - 1
                let heatDecay = missedDays * 25
                heatPercent = max(0, heatPercent - heatDecay)
                
                // Inactivity Elo Decay: -25 Elo per missed day, never dropping below 1000
                // (and never *raising* a rating that's already under 1000).
                let eloBefore = elo
                if elo > 1000 {
                    elo = max(1000, elo - missedDays * 25)
                }
                let eloDecay = eloBefore - elo
                updateSWEStats()
                
                // Inactivity Zone Demotion: 1 zone back per 2 missed days
                let zoneDrop = missedDays / 2
                if zoneDrop > 0 && currentZoneIndex > 0 {
                    let oldZone = currentZone
                    currentZoneIndex = max(0, currentZoneIndex - zoneDrop)
                    currentZone = ZoneType(rawValue: currentZoneIndex) ?? .product
                    zoneRecentResults = []
                    statusMessage = "⚠️ INACTIVITY DECAY: Away for \(missedDays) day\(missedDays > 1 ? "s" : ""). Demoted from \(oldZone.title) to \(currentZone.title). -\(eloDecay) ELO & RUSTY STATUS active!"
                } else {
                    statusMessage = "⚠️ INACTIVITY DECAY: Away for \(missedDays) day\(missedDays > 1 ? "s" : ""). -\(eloDecay) ELO & RUSTY STATUS activated!"
                }
            }
        }
        lastPlayedDateStr = todayStr
        saveStateToUserDefaults()
    }
    
    /// Title + pay come only from the best interview offer landed (ELO is a hidden skill estimate).
    func updateSWEStats() {
        if let offer = bestOffer {
            sweTitle = "\(offer.level.title) \(offer.level.code)"
            sweTC = offer.formattedComp
        } else {
            sweTitle = "Intern"
            sweTC = ""
        }
    }
    
    var heatIncreaseForCurrentZone: Int {
        switch currentZoneIndex {
        case 0: return 5   // Zone 0 (Product): +5%
        case 1: return 10  // Zone 1 (Architecture): +10%
        case 2: return 15  // Zone 2 (Systems): +15%
        case 3: return 20  // Zone 3 (Kernel): +20%
        case 4: return 22  // Zone 4 (Quantum): +22%
        case 5: return 25  // Zone 5 (AI): +25%
        default: return 5
        }
    }
    
    var heatLossForCurrentZone: Int {
        switch currentZoneIndex {
        case 0: return 10  // Zone 0 (Product): Lose 10%
        case 1: return 15  // Zone 1 (Architecture): Lose 15%
        case 2: return 20  // Zone 2 (Systems): Lose 20%
        case 3: return 25  // Zone 3 (Kernel): Lose 25%
        case 4: return 30  // Zone 4 (Quant): Lose 30%
        case 5: return 35  // Zone 5 (Terminal): Lose 35%
        default: return 10
        }
    }
    
    private func resetQuestionState() {
        isAnswered = false
        isCorrect = false
        isAwaitingSelfGrade = false
        currentPartIndex = 0
        partAnswersCorrect = [:]
        selectedOptionIndex = nil
        selectedTokenIndex = nil
        complexitySliderValue = 0
        complexitySliderChanged = false
        selectedBugLineIndex = nil
        shortAnswerInput = ""
        
        isEvaluatingAI = false
        aiFeedback = nil
        aiEvalFailed = false
        isAnalyzingChoiceAI = false
        aiChoiceAnalysis = nil
        isContestingAnswer = false
        isSubmittingAppealAI = false
        appealStatusMessage = nil
        wasContestedCreditAwarded = false
    }
        
    @Published var isLoadingNextQuestion: Bool = false
    @Published var preloadedAIChallenges: [Challenge] = []
    @Published var pendingNextChallenge: Challenge? = nil
    @Published var isNextChallengeReady: Bool = false
    private var isPreloadingAIQuestion: Bool = false
    
    func commitPendingChallenge() {
        guard let pending = pendingNextChallenge else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            self.currentChallenge = pending
            self.pendingNextChallenge = nil
            self.isNextChallengeReady = false
            self.resetQuestionState()
        }
    }
    
    func loadNextChallenge(isImmediate: Bool = false) {
        guard !isLoadingNextQuestion else { return }
        isLoadingNextQuestion = true
        
        let previousChallenge = currentChallenge
        let loadStartedAt = Date()
        // Loading screens (if a slow load shows one) talk about the pattern just practiced.
        if let pattern = previousChallenge?.pattern, previousChallenge?.isInterviewCard != true {
            AnalogyManager.shared.focusPattern = pattern
        }
        if !isImmediate {
            currentChallenge = nil
            pendingNextChallenge = nil
            isNextChallengeReady = false
        }
        resetQuestionState()
        
        // Proactively warm up quirky analogy preloader in background
        AnalogyManager.shared.preparePresentation(zone: currentZone, surge: activeCompanySurge)
        
        let setNextChallenge: (Challenge) -> Void = { [weak self] rawChallenge in
            DispatchQueue.main.async {
                guard let self = self else { return }
                // Shuffle answer slots every time a card is served (bank questions are authored with the answer mostly in slot B / slot A).
                let challenge = rawChallenge.normalizedMultiPart().withShuffledOptions()
                if !challenge.isInterviewCard {
                    self.cachedQuestionsById[challenge.id] = challenge
                }
                self.isLoadingNextQuestion = false
                self.triggerAIPreloadIfNeeded()
                
                // Fast loads (bank questions, preloaded AI) go straight onto the screen.
                // Only slow loads leave the analogy interstitial up and wait for the player to swipe.
                let isFastLoad = Date().timeIntervalSince(loadStartedAt) < 0.6
                if isImmediate || (isFastLoad && self.currentChallenge == nil) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        self.currentChallenge = challenge
                        self.pendingNextChallenge = nil
                        self.isNextChallengeReady = false
                        self.resetQuestionState()
                    }
                } else {
                    self.pendingNextChallenge = challenge
                    self.isNextChallengeReady = true
                }
            }
        }
        
        #if DEBUG
        if let p = debugLessonPattern {
            debugLessonPattern = nil
            if let lesson = CuratedLessonBank.getLesson(for: p) { setNextChallenge(lesson); return }
        }
        #endif
        // Interview loop takes priority over everything else in the feed.
        // A. Finished interview -> result card.
        if let result = pendingInterviewResult {
            endInterviewSession()
            setNextChallenge(Self.interviewCard(type: Challenge.interviewResultType, surgeRaw: result.surgeRaw))
            return
        }
        // B. Interview in progress -> next round (no lessons/retries interrupting it).
        if activeCompanySurge != .none {
            if interviewTotalRounds == 0 { interviewTotalRounds = 1 } // debug overrides / legacy saves
            loadInterviewRoundQuestion(completion: setNextChallenge)
            return
        }
        // C. Session finished -> summary card.
        if pendingSessionSummary == nil && sessionTotal >= SessionRules.length {
            completeSession()
        }
        if let summary = pendingSessionSummary {
            shownSessionSummary = summary
            pendingSessionSummary = nil
            saveStateToUserDefaults()
            setNextChallenge(Self.interviewCard(type: Challenge.sessionSummaryType, surgeRaw: "NONE"))
            return
        }
        // C2. Undecided offer (e.g. app relaunched on the offer card) -> show it again.
        if let offer = pendingOffer {
            setNextChallenge(Self.interviewCard(type: Challenge.interviewOfferType, surgeRaw: offer.surgeRaw))
            return
        }
        // D. Roll for a new offer from recruiter interest.
        if let offer = rollForOffer() {
            pendingOffer = offer
            saveStateToUserDefaults()
            HapticManager.shared.notification(.success)
            setNextChallenge(Self.interviewCard(type: Challenge.interviewOfferType, surgeRaw: offer.surgeRaw))
            return
        }
        
        // First ever card: a one-minute Big-O primer (most questions assume it).
        if totalQuestionsAnswered == 0 && !UserDefaults.standard.bool(forKey: Self.seenBigOPrimerKey) {
            UserDefaults.standard.set(true, forKey: Self.seenBigOPrimerKey)
            setNextChallenge(CuratedLessonBank.bigOPrimerLesson)
            return
        }
        
        // 0. Adaptive AI Micro-Lesson Trigger
        // Guardrails:
        // - Never trigger a masterclass if the previous card was a masterclass (strict deduplication)
        // - Require at least 4 regular questions answered between masterclasses
        let isPreviousLesson = previousChallenge?.isLesson == true
        let questionsSinceLastLesson = totalQuestionsAnswered - lastLessonQuestionIndex
        
        var shouldTriggerMasterclass = false
        var patternToTeach: String? = nil
        
        if !isPreviousLesson && questionsSinceLastLesson >= 4 {
            if let weakPattern = consecutiveWrongPerPattern.first(where: { $0.value >= 2 })?.key {
                shouldTriggerMasterclass = true
                patternToTeach = weakPattern
            } else if totalQuestionsAnswered > 0 && totalQuestionsAnswered % 8 == 0 {
                if let weakZonePattern = currentZone.allowedPatterns.first(where: { patternName in
                    if let stat = patternStats.first(where: { $0.name.lowercased() == patternName.lowercased() || patternName.lowercased().contains($0.name.lowercased()) }) {
                        return stat.isNeedsWork
                    }
                    return false
                }) {
                    shouldTriggerMasterclass = true
                    patternToTeach = weakZonePattern
                }
            }
        }
        
        // No lesson without content: hand-written lessons always work; other patterns need the AI.
        if shouldTriggerMasterclass, let p = patternToTeach,
           CuratedLessonBank.getLesson(for: p) == nil, GeminiKeyStore.apiKey.isEmpty {
            shouldTriggerMasterclass = false
        }
        
        if shouldTriggerMasterclass, let targetPattern = patternToTeach {
            consecutiveWrongPerPattern[targetPattern] = 0
            lastLessonQuestionIndex = totalQuestionsAnswered
            saveStateToUserDefaults()
            
            let normPattern = targetPattern.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Hand-written lessons (with matching visualizers) win over AI-generated ones.
            if let curated = CuratedLessonBank.getLesson(for: targetPattern) {
                setNextChallenge(curated)
                return
            }
            
            // A. Check persistent local memory cache first (instant 0ms response!)
            if let cached = cachedMasterclassesByPattern[normPattern] ?? cachedMasterclassesByPattern[targetPattern] {
                setNextChallenge(cached)
                return
            }
            
            // B. Check preloaded masterclass queue
            if let preloaded = preloadedMasterclassesByPattern.removeValue(forKey: normPattern) {
                cachedMasterclassesByPattern[normPattern] = preloaded
                saveStateToUserDefaults()
                setNextChallenge(preloaded)
                return
            }
            
            // C. Dynamic generation with offline fallback
            generateAIPatternLesson(pattern: targetPattern, mistakeContext: previousChallenge?.title) { [weak self] aiLesson in
                guard let self = self else { return }
                if let aiLesson = aiLesson {
                    self.cachedMasterclassesByPattern[normPattern] = aiLesson
                    self.saveStateToUserDefaults()
                    setNextChallenge(aiLesson)
                } else {
                    // AI failed: skip the lesson and serve a normal question instead.
                    self.generateAIZoneQuestionFallback(zoneQuestions: self.fetchZoneChallenges(zoneIndex: self.currentZoneIndex), completion: setNextChallenge)
                }
            }
            return
        }
        
        // 1. Spaced repetition: serve the earliest due review (never the card just answered).
        let previousSourceId = previousChallenge?.reviewSourceId ?? previousChallenge?.id
        if let review = reviews.first(where: { $0.isDue(answerCount: totalQuestionsAnswered) && $0.questionId != previousSourceId }) {
            if let base = review.snapshot ?? cachedQuestionsById[review.questionId]
                ?? QuestionBank.question(withId: review.questionId)
                ?? CompanySurgeQuestionBank.question(withId: review.questionId) {
                let serve: (Challenge) -> Void = { challenge in
                    var tagged = challenge
                    tagged.reviewSourceId = review.questionId
                    setNextChallenge(tagged)
                }
                // With AI, review a fresh variant (tests the idea, not the memorised answer).
                generateAITwistQuestion(baseChallenge: base) { twisted in
                    serve(twisted ?? base)
                }
                return
            }
            // Question no longer exists anywhere: drop it.
            reviews.removeAll { $0.questionId == review.questionId }
        }
        
        // 4. Standard Zone Question Fetch (Preloaded AI Queue -> Current Zone Bank Unseen -> Dynamic AI Twist/Generation -> Random Bank Fallback)
        // Check preloaded queue FIRST for instantaneous 0ms feed transition
        if !preloadedAIChallenges.isEmpty {
            let preloaded = preloadedAIChallenges.removeFirst()
            seenStandardQuestionIds.insert(preloaded.id)
            saveStateToUserDefaults()
            setNextChallenge(preloaded)
            return
        }
        
        let zoneQuestions = fetchZoneChallenges(zoneIndex: currentZoneIndex)
        var unseenZoneQuestions = zoneQuestions.filter { !seenStandardQuestionIds.contains($0.id) }
        // New players: a fixed, gentle first session (hash maps, stacks, two pointers…) before random picks.
        if currentZoneIndex == 0, totalQuestionsAnswered < Self.onboardingSequence.count,
           let nextId = Self.onboardingSequence.first(where: { !seenStandardQuestionIds.contains($0) }),
           let first = unseenZoneQuestions.first(where: { $0.id == nextId }) {
            unseenZoneQuestions = [first]
        }
        #if DEBUG
        if let forcedType = debugQuestionType {
            let typed = QuestionBank.allQuestions.filter { $0.type == forcedType || ($0.parts != nil && forcedType == "multi_part") }
            if !typed.isEmpty { unseenZoneQuestions = typed }
        }
        if let forcedId = UserDefaults.standard.string(forKey: "debugQuestionId"), let forced = QuestionBank.question(withId: forcedId) {
            unseenZoneQuestions = [forced]
        }
        #endif
        
        if let challenge = unseenZoneQuestions.randomElement() {
            seenStandardQuestionIds.insert(challenge.id)
            saveStateToUserDefaults()
            setNextChallenge(challenge)
            return
        } else {
            // Zone static questions exhausted & preloaded queue empty -> Live AI generation fallback
            let shouldTwist = Int.random(in: 1...100) <= 50
            if shouldTwist, let baseChallenge = zoneQuestions.randomElement() {
                generateAITwistQuestion(baseChallenge: baseChallenge) { [weak self] twistedChallenge in
                    guard let self = self else { return }
                    if let twistedChallenge = twistedChallenge {
                        self.seenStandardQuestionIds.insert(twistedChallenge.id)
                        self.saveStateToUserDefaults()
                        setNextChallenge(twistedChallenge)
                    } else {
                        self.generateAIZoneQuestionFallback(zoneQuestions: zoneQuestions, completion: setNextChallenge)
                    }
                }
                return
            } else {
                generateAIZoneQuestionFallback(zoneQuestions: zoneQuestions, completion: setNextChallenge)
                return
            }
        }
    }
    
    // MARK: - Proactive Background AI Preloader
    
    func triggerAIPreloadIfNeeded() {
        guard !isPreloadingAIQuestion else { return }
        
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else { return }
        
        // If current card is a lesson, proactively preload reinforcement practice for its pattern
        if let current = currentChallenge, current.isLesson, let pattern = current.pattern {
            preloadAIPracticeQuestion(for: pattern)
        }
        
        guard preloadedAIChallenges.count < 3 else { return }
        // Curated bank questions come first; only spend AI calls when this zone is nearly exhausted.
        let unseenInZone = fetchZoneChallenges(zoneIndex: currentZoneIndex).filter { !seenStandardQuestionIds.contains($0.id) }.count
        guard unseenInZone < 3 else { return }
        
        isPreloadingAIQuestion = true
        let zoneQuestions = fetchZoneChallenges(zoneIndex: currentZoneIndex)
        
        let shouldTwist = Int.random(in: 1...100) <= 50
        if shouldTwist, let baseChallenge = zoneQuestions.randomElement() {
            generateAITwistQuestion(baseChallenge: baseChallenge) { [weak self] twistedChallenge in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    self.isPreloadingAIQuestion = false
                    if let twisted = twistedChallenge, !self.preloadedAIChallenges.contains(where: { $0.id == twisted.id }) {
                        self.preloadedAIChallenges.append(twisted)
                        if self.preloadedAIChallenges.count < 3 {
                            self.triggerAIPreloadIfNeeded()
                        }
                    } else {
                        self.preloadAIZoneQuestionFallback(zoneQuestions: zoneQuestions)
                    }
                }
            }
        } else {
            preloadAIZoneQuestionFallback(zoneQuestions: zoneQuestions)
        }
    }
    
    func preloadAIMasterclass(for pattern: String) {
        let normPattern = pattern.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard cachedMasterclassesByPattern[normPattern] == nil,
              preloadedMasterclassesByPattern[normPattern] == nil,
              CuratedLessonBank.getLesson(for: pattern) == nil,   // curated lessons need no preload
              !GeminiKeyStore.apiKey.isEmpty else { return }
        
        generateAIPatternLesson(pattern: pattern, mistakeContext: currentChallenge?.title) { [weak self] aiLesson in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if let lesson = aiLesson {
                    self.cachedMasterclassesByPattern[normPattern] = lesson
                    self.saveStateToUserDefaults()
                }
            }
        }
    }
    
    func preloadAIPracticeQuestion(for pattern: String) {
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else { return }
        
        let zoneQuestions = fetchZoneChallenges(zoneIndex: currentZoneIndex)
        if let base = zoneQuestions.first(where: { ($0.pattern ?? "").lowercased().contains(pattern.lowercased()) }) {
            generateAITwistQuestion(baseChallenge: base) { [weak self] practiceChallenge in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    if let challenge = practiceChallenge {
                        if !self.preloadedAIChallenges.contains(where: { $0.id == challenge.id }) {
                            self.preloadedAIChallenges.insert(challenge, at: 0)
                        }
                    }
                }
            }
        }
    }
    
    private func preloadAIZoneQuestionFallback(zoneQuestions: [Challenge]) {
        generateAIZoneQuestion(zone: currentZone) { [weak self] aiChallenge in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isPreloadingAIQuestion = false
                if let aiQuestion = aiChallenge, !self.preloadedAIChallenges.contains(where: { $0.id == aiQuestion.id }) {
                    self.preloadedAIChallenges.append(aiQuestion)
                    if self.preloadedAIChallenges.count < 2 {
                        self.triggerAIPreloadIfNeeded()
                    }
                }
            }
        }
    }
    
    private func generateAIZoneQuestionFallback(zoneQuestions: [Challenge], completion: @escaping (Challenge) -> Void) {
        generateAIZoneQuestion(zone: currentZone) { [weak self] aiChallenge in
            guard let self = self else { return }
            if let aiChallenge = aiChallenge {
                self.seenStandardQuestionIds.insert(aiChallenge.id)
                self.saveStateToUserDefaults()
                completion(aiChallenge)
            } else {
                if let fallback = zoneQuestions.randomElement() {
                    completion(fallback)
                } else {
                    self.loadFallbackChallenge(completion: completion)
                }
            }
        }
    }
    
    private func fetchZoneChallenges(zoneIndex: Int) -> [Challenge] {
        QuestionBank.questions(forZone: zoneIndex)
    }
    
    /// Decodes an AI-generated question and checks its answer key is self-consistent:
    /// `correctAnswer` must be one of the options (and wins over `correctIndex` if they disagree),
    /// and a bug hunt's `buggyLine` must actually appear in the code. Inconsistent output is dropped.
    static func verifiedAIChallenge(_ data: Data) -> Challenge? {
        guard var challenge = try? JSONDecoder().decode(Challenge.self, from: data) else { return nil }
        let raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let norm: (String) -> String = { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        
        if challenge.type == "bug_hunt" {
            guard let code = challenge.code else { return nil }
            let lines = code.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            if let buggy = raw["buggyLine"] as? String, !buggy.isEmpty {
                guard let idx = lines.firstIndex(where: { norm($0) == norm(buggy) }) else { return nil }
                challenge.correctLineIndex = idx
            }
            return challenge
        }
        
        guard ["multiple_choice", "cloze", "approach_review", "mcq"].contains(challenge.type) else { return challenge }
        guard let options = challenge.options, options.count >= 2, Set(options.map(norm)).count == options.count else { return nil }
        if let answer = raw["correctAnswer"] as? String, !answer.isEmpty {
            guard let idx = options.firstIndex(where: { norm($0) == norm(answer) }) else { return nil }
            challenge.correctIndex = idx
        } else if let idx = challenge.correctIndex, !(0..<options.count).contains(idx) {
            return nil
        }
        return challenge
    }
    
    private func processAndShuffleAIChallenge(_ challenge: Challenge) -> Challenge {
        var mutable = challenge.sanitizedForAntiLeak()
        
        // Clean title if it contains [TWIST], [Twist], Variant, etc.
        var title = mutable.title
        title = title.replacingOccurrences(of: #"(?i)\[\s*twist(ed)?\s*\]\s*"#, with: "", options: .regularExpression)
        title = title.replacingOccurrences(of: #"(?i)\(\s*twist(ed)?\s*\)\s*"#, with: "", options: .regularExpression)
        title = title.replacingOccurrences(of: #"(?i)\s+variant$"#, with: "", options: .regularExpression)
        title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty || title.lowercased() == "variant" {
            title = mutable.pattern ?? "Algorithm Challenge"
        }
        mutable.title = title
        
        // Ensure non-empty valid pattern from allowedPatterns
        if mutable.pattern == nil || mutable.pattern?.lowercased() == "general" || mutable.pattern?.isEmpty == true {
            mutable.pattern = currentZone.allowedPatterns.randomElement() ?? "Hash Map"
        }
        
        // Normalize type
        let normalizedType = mutable.type.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if normalizedType == "mcq" || normalizedType == "approach_review" {
            mutable.type = "multiple_choice"
        }
        
        // Type-specific post-processing and safeguards
        switch mutable.type {
        case "multiple_choice", "cloze":
            // Shuffle options and recalculate correctIndex for multiple_choice and cloze
            if let options = mutable.options, options.count >= 2 {
                let origCorrectIdx = min(max(0, mutable.correctIndex ?? 0), options.count - 1)
                let correctAnswerText = options[origCorrectIdx]
                
                let shuffled = options.shuffled()
                if let newCorrectIdx = shuffled.firstIndex(of: correctAnswerText) {
                    mutable.options = shuffled
                    mutable.correctIndex = newCorrectIdx
                }
            }
            
        case "complexity":
            // Complexity must follow the standard progression array without being shuffled
            let standardComplexities = ["O(1)", "O(log n)", "O(n)", "O(n log n)", "O(n²)", "O(2ⁿ)"]
            mutable.options = standardComplexities
            let cIdx = mutable.correctIndex ?? 0
            mutable.correctIndex = min(max(0, cIdx), standardComplexities.count - 1)
            
        case "ordering":
            // Ordering options are generated in their correct 1..N sequence.
            // Do NOT shuffle mutable.options here — OrderingSorterView shuffles them client-side in availablePool.
            break
            
        case "bug_hunt":
            // Ensure code exists and correctLineIndex is valid
            if let code = mutable.code {
                let lines = code.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                if !lines.isEmpty {
                    var targetLine = mutable.correctLineIndex ?? (mutable.correctIndex ?? 1)
                    // Function headers (line 0) are never the bug in algorithmic challenges; default to inner logic if 0
                    if targetLine == 0 && lines.count > 1 {
                        targetLine = min(lines.count - 1, 2)
                    }
                    mutable.correctLineIndex = min(max(0, targetLine), lines.count - 1)
                }
            }
            
        default:
            break
        }
        
        return mutable
    }

    private func generateAITwistQuestion(baseChallenge: Challenge, completion: @escaping (Challenge?) -> Void) {
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else {
            completion(nil)
            return
        }
        
        let codeSnippet = baseChallenge.code != nil ? "\"\(baseChallenge.code!.replacingOccurrences(of: "\"", with: "\\\"").replacingOccurrences(of: "\n", with: "\\n"))\"" : "null"
        let isBugHunt = baseChallenge.type == "bug_hunt"
        
        var baseAnswerText = "Unknown"
        if let opts = baseChallenge.options, let idx = baseChallenge.correctIndex, idx >= 0, idx < opts.count {
            baseAnswerText = opts[idx]
        } else if let expected = baseChallenge.expectedOutput, !expected.isEmpty {
            baseAnswerText = expected
        } else if let lineIdx = baseChallenge.correctLineIndex {
            baseAnswerText = "Line \(lineIdx)"
        }
        let baseExplanation = baseChallenge.explanation ?? ""
        let cleanBaseTitle = baseChallenge.title
            .replacingOccurrences(of: #"(?i)\[\s*twist(ed)?\s*\]\s*"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\(\s*twist(ed)?\s*\)\s*"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\s+variant$"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let basePattern = baseChallenge.pattern ?? currentZone.allowedPatterns.first ?? "General"
        let baseDifficulty = baseChallenge.difficulty ?? "medium"
        
        let promptText = """
        Create a fresh variation of this question by adding a constraint that changes the correct answer.
        
        BASE: \(cleanBaseTitle.isEmpty ? basePattern : cleanBaseTitle) | Pattern: \(basePattern) | Type: \(baseChallenge.type)
        Description: \(baseChallenge.description)
        \(baseChallenge.code != nil ? "Code:\n\(baseChallenge.code!)" : "")
        Original Answer: \(baseAnswerText)
        \(baseExplanation.isEmpty ? "" : "Explanation: \(baseExplanation)")
        
        RULES:
        1. Add a new constraint (e.g. streaming data, O(1) memory, pre-sorted input, duplicates, circular structure) that invalidates the original answer "\(baseAnswerText)". The correct answer MUST be different.
        2. Stay within NeetCode 150 scope — no n=10^18, no matrix exponentiation, no FFT.
        3. Write a standalone scenario (under 60 words, max 2 sentences). Never say "modified", "variant", "as before", "what if instead".
        4. Options: under 10 words each. Name the technique directly. Never start with "A"/"An".
        5. Include the original answer as an incorrect distractor.
        6. Title: 2-4 word engineering scenario. Never include "[Twist]" or "Variant".
        7. Type: \(baseChallenge.type). If bug_hunt: 4-8 lines with 1 bug, set correctLineIndex (0-indexed). If complexity: use ["O(1)","O(log n)","O(n)","O(n log n)","O(n²)","O(2ⁿ)"].
        
        ANSWER CHECK: Solve it yourself before writing JSON. Exactly one option is correct; the others are plausible mistakes a candidate would really make. "correctAnswer" must be copied verbatim from "options" and match "correctIndex".
        
        Return JSON ONLY:
        {
          "id": "ai_twist_\(baseChallenge.id)_\(Int.random(in: 1000...9999))",
          "title": "Fresh Title",
          "description": "2 sentence scenario.",
          "type": "\(baseChallenge.type)",
          "options": ["Option A", "Option B", "Option C", "Option D"],
          "correctIndex": <index of the correct option>,
          "correctAnswer": "<copy the correct option's text exactly>",
          "correctLineIndex": \(isBugHunt ? "<0-based index of the buggy line>" : "null"),
          "buggyLine": \(isBugHunt ? "\"<copy the buggy line exactly>\"" : "null"),
          "explanation": "Why the new constraint changes the answer.",
          "code": \(codeSnippet),
          "difficulty": "\(baseDifficulty)",
          "pattern": "\(basePattern)",
          "treeNodes": null
        }
        """
        
        callGeminiWithFallback(apiKey: storedKey, prompt: promptText) { [weak self] result in
            guard let self = self else { completion(nil); return }
            switch result {
            case .success(let jsonStr):
                let cleaned = jsonStr
                    .replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if let data = cleaned.data(using: .utf8),
                   var challenge = Self.verifiedAIChallenge(data) {
                    
                    // Clean title of any leaked twist tags
                    challenge.title = challenge.title
                        .replacingOccurrences(of: #"(?i)\[\s*twist(ed)?\s*\]\s*"#, with: "", options: .regularExpression)
                        .replacingOccurrences(of: #"(?i)\(\s*twist(ed)?\s*\)\s*"#, with: "", options: .regularExpression)
                        .replacingOccurrences(of: #"(?i)\s+variant$"#, with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if challenge.title.isEmpty || challenge.title.lowercased() == "variant" {
                        challenge.title = "\(basePattern) Scenario"
                    }
                    
                    let processed = self.processAndShuffleAIChallenge(challenge)
                    
                    // Verify answer differentiation: If AI still generated the identical answer to the base question, discard and fallback
                    if let opts = processed.options, let cIdx = processed.correctIndex, cIdx >= 0, cIdx < opts.count {
                        let newAnswer = opts[cIdx].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        let oldAnswer = baseAnswerText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        if !oldAnswer.isEmpty && oldAnswer != "unknown" && newAnswer == oldAnswer && opts.count > 1 {
                            print("[generateAITwistQuestion] AI generated identical answer to base question ('\(newAnswer)'). Falling back.")
                            completion(nil)
                            return
                        }
                    }
                    
                    completion(processed)
                    return
                }
                completion(nil)
            case .failure:
                completion(nil)
            }
        }
    }
    
    private func generateAIZoneQuestion(zone: ZoneType, completion: @escaping (Challenge?) -> Void) {
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else {
            completion(nil)
            return
        }
        
        // Skill Matrix Integration: Prioritize weak patterns (< 60% accuracy) in the current zone
        let weakZonePatterns = zone.allowedPatterns.filter { patternName in
            if let stat = patternStats.first(where: { $0.name.lowercased() == patternName.lowercased() || patternName.lowercased().contains($0.name.lowercased()) }) {
                return stat.isNeedsWork
            }
            return false
        }
        
        let targetPattern: String
        if !weakZonePatterns.isEmpty && Int.random(in: 1...100) <= 65 {
            targetPattern = weakZonePatterns.randomElement()!
        } else {
            targetPattern = zone.allowedPatterns.randomElement() ?? "Hash Map"
        }
        
        let chosenType = ["multiple_choice", "multiple_choice", "bug_hunt", "approach_review", "cloze", "complexity", "ordering"].randomElement() ?? "multiple_choice"
        let isTreePattern = targetPattern.lowercased().contains("tree")
        
        let targetDifficulty: String
        if elo >= 1850 || zone == .quant || zone == .terminal || zone == .ai {
            targetDifficulty = "hard"
        } else if elo >= 1400 || zone == .cloud || zone == .data {
            targetDifficulty = "medium"
        } else {
            targetDifficulty = zone == .product ? "easy" : "medium"
        }
        
        let promptText = """
        Generate a coding question testing "\(targetPattern)" at "\(targetDifficulty)" difficulty.
        
        RULES:
        1. Description: 2 sentences max, under 60 words. No jargon or backstory.
        2. NeetCode 150 scope: n ≤ 10^5. No competitive programming tricks (matrix exponentiation, FFT, segment trees, NTT). Fresh retelling inspired by FAANG interviews, not a direct LeetCode copy.
        3. Options: under 10 words each. Name the technique directly. Never start with "A"/"An". All 4 plausible, 2+ wrong options should be common mistakes.
        4. Don't name "\(targetPattern)" in the description for MCQ/cloze. For ordering/bug_hunt, name the algorithm in the title.
        5. Self-contained scenario. Never say "modified", "variant", "what if instead".
        6. Type: "\(chosenType)"
           - multiple_choice/approach_review: 4 options.
           - bug_hunt: 4-8 lines Python/Swift, 1 bug, set correctLineIndex (0-indexed).
           - cloze: code with `___`, 4 candidate tokens.
           - complexity: options ["O(1)","O(log n)","O(n)","O(n log n)","O(n²)","O(2ⁿ)"].
           - ordering: title names the routine, options are 3-4 steps in correct order.
        
        ANSWER CHECK: Solve it yourself before writing JSON. Exactly one option is correct; the others are plausible mistakes a candidate would really make. "correctAnswer" must be copied verbatim from "options" and match "correctIndex".
        
        Return JSON ONLY:
        {
          "id": "ai_zone_\(zone.rawValue)_\(Int.random(in: 10000...99999))",
          "title": "3-5 Word Title",
          "description": "2 sentence question.",
          "type": "\(chosenType)",
          "options": \(chosenType == "complexity" ? "[\"O(1)\", \"O(log n)\", \"O(n)\", \"O(n log n)\", \"O(n²)\", \"O(2ⁿ)\"]" : "[\"Option A\", \"Option B\", \"Option C\", \"Option D\"]"),
          "correctIndex": <index of the correct option>,
          "correctAnswer": "<copy the correct option's text exactly>",
          "correctLineIndex": \(chosenType == "bug_hunt" ? "<0-based index of the buggy line>" : "null"),
          "buggyLine": \(chosenType == "bug_hunt" ? "\"<copy the buggy line exactly>\"" : "null"),
          "explanation": "1-2 sentence explanation.",
          "code": \(chosenType == "bug_hunt" || chosenType == "cloze" ? "\"<the code, using \\\\n for newlines>\"" : "null"),
          "difficulty": "\(targetDifficulty)",
          "pattern": "\(targetPattern)",
          "treeNodes": \(isTreePattern ? "[4, 2, 7, 1, 3, 6, 9]" : "null")
        }
        """
        
        callGeminiWithFallback(apiKey: storedKey, prompt: promptText) { [weak self] result in
            guard let self = self else { completion(nil); return }
            switch result {
            case .success(let jsonStr):
                let cleaned = jsonStr
                    .replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if let data = cleaned.data(using: .utf8),
                   let challenge = Self.verifiedAIChallenge(data) {
                    let processed = self.processAndShuffleAIChallenge(challenge)
                    completion(processed)
                    return
                }
                completion(nil)
            case .failure:
                completion(nil)
            }
        }
    }
    
    private func generateAICompanySurgeQuestion(surge: CompanySurge, completion: @escaping (Challenge?) -> Void) {
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else {
            completion(nil)
            return
        }
        
        let targetPattern = currentZone.allowedPatterns.randomElement() ?? "System Design"
        let chosenType = ["multiple_choice", "multiple_choice", "bug_hunt", "approach_review"].randomElement() ?? "multiple_choice"
        
        let promptText = """
        Generate a \(surge.title) interview question testing "\(targetPattern)".
        
        RULES:
        1. NeetCode 150 scope: n ≤ 10^5. No competitive programming tricks. Fresh FAANG-inspired scenario.
        2. Description: 2 sentences max, under 60 words. Self-contained, never say "modified" or "variant".
        3. Options: under 10 words each, technique name only. Never start with "A"/"An".
        4. Don't mention "\(targetPattern)" in title or description.
        5. Type: "\(chosenType)". If bug_hunt: 5-10 line code with 1 bug, set correctLineIndex (0-indexed). If MCQ/approach_review: 4 options, randomize correctIndex.
        
        ANSWER CHECK: Solve it yourself before writing JSON. Exactly one option is correct; the others are plausible mistakes a candidate would really make. "correctAnswer" must be copied verbatim from "options" and match "correctIndex".
        
        Return JSON ONLY:
        {
          "id": "ai_surge_\(surge.rawValue)_\(Int.random(in: 10000...99999))",
          "title": "\(surge.title) Engineering Scenario",
          "description": "2 sentence scenario.",
          "type": "\(chosenType)",
          "options": ["Option 1", "Option 2", "Option 3", "Option 4"],
          "correctIndex": <index of the correct option>,
          "correctAnswer": "<copy the correct option's text exactly>",
          "correctLineIndex": \(chosenType == "bug_hunt" ? "<0-based index of the buggy line>" : "null"),
          "buggyLine": \(chosenType == "bug_hunt" ? "\"<copy the buggy line exactly>\"" : "null"),
          "explanation": "2-sentence rationale.",
          "code": \(chosenType == "bug_hunt" ? "\"<5-10 line function, using \\\\n for newlines>\"" : "null"),
          "difficulty": "hard",
          "pattern": "\(targetPattern)",
          "treeNodes": null
        }
        """
        
        callGeminiWithFallback(apiKey: storedKey, prompt: promptText) { [weak self] result in
            guard let self = self else { completion(nil); return }
            switch result {
            case .success(let jsonStr):
                let cleaned = jsonStr
                    .replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if let data = cleaned.data(using: .utf8),
                   let challenge = Self.verifiedAIChallenge(data) {
                    let processed = self.processAndShuffleAIChallenge(challenge)
                    completion(processed)
                    return
                }
                completion(nil)
            case .failure:
                completion(nil)
            }
        }
    }
    
    // MARK: - Dynamic AI Pattern Masterclass Generator
    
    /// Which lesson visualizer fits a pattern, plus how the AI should fill its step fields.
    static func lessonVisualizer(for pattern: String) -> (type: String, fields: String, example: String) {
        let p = pattern.lowercased()
        if p.contains("window") {
            return ("sliding_window", "Each step sets leftIndex/rightIndex = the window bounds in arrayItems.", "\"arrayItems\": [<ints>], \"target\": <int or null>,")
        }
        if p.contains("pointer") {
            return ("two_pointers", "Each step sets leftIndex and rightIndex (pointer positions in arrayItems).", "\"arrayItems\": [<sorted ints>], \"target\": <int or null>,")
        }
        if p.contains("binary search") {
            return ("binary_search", "Each step sets leftIndex (lo), rightIndex (hi), midIndex (mid).", "\"arrayItems\": [<sorted ints>], \"target\": <int>,")
        }
        if p.contains("stack") || p.contains("queue") {
            return ("stack", "Each step sets leftIndex (current index in arrayItems) and stackItems (stack contents bottom to top, as strings).", "\"arrayItems\": [<ints>],")
        }
        if p.contains("heap") || p.contains("priority") {
            return ("stack", "Show the heap's contents in sorted order as stackItems (strings, smallest first) and leftIndex = the element being processed.", "\"arrayItems\": [<ints>],")
        }
        if p.contains("hash") {
            return ("hash_map", "Each step sets leftIndex (current index), stackItems (map entries so far like \"4 → 2\"), and highlightIndices when a match is found.", "\"arrayItems\": [<ints>], \"target\": <int or null>,")
        }
        if p.contains("dynamic") || p == "dp" || p.contains("knapsack") {
            return ("dp_table", "Each step sets dpValues (the dp row filled so far), leftIndex (cell being computed), highlightIndices (cells it depends on). arrayItems has one 0 per dp cell.", "\"arrayItems\": [0, 0, 0, 0, 0, 0],")
        }
        if p.contains("linked") {
            return ("linked_list", "arrayItems are node values in order. Each step sets leftIndex = prev index (-1 for None) and rightIndex = curr index.", "\"arrayItems\": [<ints>],")
        }
        if p.contains("tree") || p.contains("trie") {
            return ("tree_traversal", "treeNodes is a level-order binary tree (null for missing). Each step sets treeActiveNode (a node VALUE) and treeVisitedNodes (values visited so far, in order).", "\"treeNodes\": [<level-order ints/null>],")
        }
        if p.contains("graph") || p.contains("bfs") || p.contains("dfs") || p.contains("topolog") || p.contains("union") {
            return ("graph", "arrayItems are node labels 0..n-1 and edges are [a, b] index pairs. Each step sets treeActiveNode (node index), treeVisitedNodes (indices done), stackItems (queue/stack contents as strings).", "\"arrayItems\": [0, 1, 2, 3, 4], \"edges\": [[0, 1], ...],")
        }
        if p.contains("interval") || p.contains("greedy") {
            return ("intervals", "intervals are [start, end] pairs sorted by start. Each step sets highlightIndices (interval being considered) and stackItems (result so far like \"1–6\").", "\"intervals\": [[<start>, <end>], ...],")
        }
        return ("general", "Each step sets highlightIndices (indices of arrayItems involved in that step).", "\"arrayItems\": [<ints>],")
    }
    
    func generateAIPatternLesson(pattern: String, mistakeContext: String? = nil, completion: @escaping (Challenge?) -> Void) {
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else {
            completion(nil)
            return
        }
        
        let mistakeNote = mistakeContext.map { "The player just missed a question titled \"\($0)\". Use an example close to it." } ?? ""
        let visual = Self.lessonVisualizer(for: pattern)
        
        let promptText = """
        Write a short masterclass lesson that teaches the "\(pattern)" pattern to someone preparing for coding interviews.
        \(mistakeNote)
        
        The lesson is shown as swipeable pages: the idea, a step-through visual, the recipe, a Python template, and gotchas. Keep every string short and concrete; no filler.
        
        VISUAL: use visualizerType "\(visual.type)". \(visual.fields)
        Pick ONE small example (4-8 items) and make every step's numbers actually correct for it. 4-6 steps. Each "annotation" is 1-2 sentences explaining what changed and why; "stateSummary" is a 2-5 word label.
        
        Return JSON ONLY:
        {
          "id": "ai_lesson_\(pattern.lowercased().replacingOccurrences(of: " ", with: "_"))_\(Int.random(in: 1000...9999))",
          "title": "\(pattern)",
          "description": "<1-2 sentences: what the pattern does and what brute force it replaces>",
          "type": "lesson",
          "difficulty": "core",
          "pattern": "\(pattern)",
          "lessonPayload": {
            "visualizerType": "\(visual.type)",
            "whenToUse": ["<3 short phrases from problem statements that signal this pattern>"],
            "coreIntuition": "<one-sentence mental model>",
            "recipeSteps": ["<3-4 imperative steps>"],
            "codeTemplate": "<6-12 line Python function, using \\\\n for newlines>",
            "complexityNote": "Time: O(...). Space: O(...).",
            "pitfalls": ["<2 mistakes candidates really make, each with the fix>"],
            \(visual.example)
            "steps": [<4-6 step objects as described above>]
          }
        }
        """
        
        callGeminiWithFallback(apiKey: storedKey, prompt: promptText) { [weak self] result in
            guard self != nil else { completion(nil); return }
            switch result {
            case .success(let jsonStr):
                let cleaned = jsonStr
                    .replacingOccurrences(of: "```json", with: "")
                    .replacingOccurrences(of: "```", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if let data = cleaned.data(using: .utf8),
                   let challenge = try? JSONDecoder().decode(Challenge.self, from: data) {
                    completion(challenge)
                    return
                }
                completion(nil)
            case .failure:
                completion(nil)
            }
        }
    }
    
    // MARK: - Lesson Masterclass Absorption
    
    func absorbLesson(pattern: String) {
        isAnswered = true
        isCorrect = true
        consecutiveWrongPerPattern[pattern] = 0
        patternsInReinforcement.insert(pattern)
        
        // Active studying grants a heat charge
        heatPercent = min(100, heatPercent + 12)
        
        // Find or queue a targeted practice challenge on this pattern into retryQueue
        let zoneQuestions = fetchZoneChallenges(zoneIndex: currentZoneIndex)
        if let matchingChallenge = zoneQuestions.first(where: {
            let p = ($0.pattern ?? "").lowercased()
            return p == pattern.lowercased() || p.contains(pattern.lowercased())
        }) {
            reviews.removeAll { $0.questionId == matchingChallenge.id }
            // Practice question right after the lesson.
            reviews.insert(ReviewItem(questionId: matchingChallenge.id, stage: 0, dueAfterAnswerCount: totalQuestionsAnswered), at: 0)
        }
        
        statusMessage = "🧠 \(pattern) Masterclass Absorbed! Practice challenge queued."
        saveStateToUserDefaults()
    }
    
    private func loadFallbackChallenge(completion: @escaping (Challenge) -> Void) {
        let fallback = Challenge(
            id: "swift_fallback_\(Int.random(in: 1000...9999))",
            title: "UI Session Store",
            description: "A web app needs to preserve a user's unsubmitted form state across page reloads without sending data to the backend server. Which browser storage API is best?",
            type: "multiple_choice",
            options: [
                "sessionStorage or localStorage",
                "HTTP-only cookies",
                "IndexedDB sync worker",
                "Memory Cache API"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Web Storage API (sessionStorage/localStorage) stores key-value strings directly in the browser, persisting locally without backend overhead.",
            code: nil,
            difficulty: "easy",
            pattern: "Hash Map",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: nil,
            parts: nil
        )
        completion(fallback)
    }
    
    private func loadCompanyBankChallenge(completion: @escaping (Challenge) -> Void) {
        let usedThisLoop = interviewQuestionIds
        let question = CompanySurgeQuestionBank.getUnseenQuestion(for: activeCompanySurge, excluding: seenSurgeQuestionIds.union(usedThisLoop))
            ?? CompanySurgeQuestionBank.getQuestions(for: activeCompanySurge).filter { !usedThisLoop.contains($0.id) }.randomElement()
            ?? CompanySurgeQuestionBank.getRandomQuestion(for: activeCompanySurge)
            ?? CompanySurgeQuestionBank.genericSurgeQuestions(for: activeCompanySurge).first!
        
        seenSurgeQuestionIds.insert(question.id)
        saveStateToUserDefaults()
        completion(question)
    }
    
    // MARK: - Sessions (10 answered cards -> summary) & streak
    
    private func resetSessionCounters() {
        sessionTotal = 0
        sessionCorrect = 0
        sessionPatterns = [:]
        sessionStartInterest = heatPercent
        sessionStartZone = currentZoneIndex
    }
    
    private func recordSessionAnswer(correct: Bool) {
        if sessionTotal == 0 {
            sessionStartInterest = heatPercent
            sessionStartZone = currentZoneIndex
        }
        sessionTotal += 1
        if correct { sessionCorrect += 1 }
        let pattern = currentChallenge?.pattern ?? "General"
        var tally = sessionPatterns[pattern] ?? SessionPatternTally()
        tally.total += 1
        if correct { tally.correct += 1 }
        sessionPatterns[pattern] = tally
    }
    
    /// Builds the summary card for the finished session and extends the daily streak.
    private func completeSession() {
        let today = Self.dayString(Date())
        let yesterday = Self.dayString(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        let extended = lastStreakDateStr != today
        if extended {
            streak = (lastStreakDateStr == yesterday) ? streak + 1 : 1
            lastStreakDateStr = today
            streakDays = Array((streakDays + [today]).suffix(30))
        }
        
        let soon = ReviewItem.startOfDay(inDays: 2)
        let reviewsDueSoon = reviews.filter { $0.stage > 0 && ($0.dueDate ?? .distantPast) < soon }.count
        let weakest = sessionPatterns
            .filter { $0.value.correct < $0.value.total }
            .min { Double($0.value.correct) / Double($0.value.total) < Double($1.value.correct) / Double($1.value.total) }?
            .key
        
        pendingSessionSummary = SessionSummary(
            correct: sessionCorrect,
            total: sessionTotal,
            patterns: sessionPatterns,
            interestBefore: sessionStartInterest,
            interestAfter: heatPercent,
            zoneBefore: sessionStartZone,
            zoneAfter: currentZoneIndex,
            zoneMasteryCorrect: zoneMasteryCorrect,
            streak: streak,
            extendedStreak: extended,
            reviewsDueSoon: reviewsDueSoon,
            weakestPattern: weakest
        )
        resetSessionCounters()
        HapticManager.shared.notification(.success)
        saveStateToUserDefaults()
    }
    
    // MARK: - Spaced-repetition reviews
    
    /// Updates the review schedule after an answer: reviewed questions move up a stage (or reset on a miss);
    /// newly missed questions are scheduled to come back a few cards later.
    private func recordReviewOutcome(correct: Bool) {
        guard let challenge = currentChallenge, !challenge.isLesson, !challenge.isInterviewCard else { return }
        let sourceId = challenge.reviewSourceId ?? challenge.id
        
        if let idx = reviews.firstIndex(where: { $0.questionId == sourceId }), challenge.reviewSourceId != nil {
            if correct {
                if reviews[idx].stage >= ReviewItem.finalStage {
                    reviews.remove(at: idx)   // graduated
                } else {
                    reviews[idx].stage += 1
                    reviews[idx].dueDate = ReviewItem.startOfDay(inDays: ReviewItem.stageDelaysDays[reviews[idx].stage - 1])
                }
            } else {
                reviews[idx].stage = 0
                reviews[idx].dueDate = nil
                reviews[idx].dueAfterAnswerCount = totalQuestionsAnswered + ReviewItem.cardsUntilFirstReview
            }
            return
        }
        
        guard !correct, !reviews.contains(where: { $0.questionId == sourceId }) else { return }
        let inStaticBank = QuestionBank.question(withId: sourceId) != nil || CompanySurgeQuestionBank.question(withId: sourceId) != nil
        var original = challenge
        original.reviewSourceId = nil
        reviews.append(ReviewItem(
            questionId: sourceId,
            stage: 0,
            snapshot: inStaticBank ? nil : original,
            dueAfterAnswerCount: totalQuestionsAnswered + ReviewItem.cardsUntilFirstReview
        ))
    }
    
    // MARK: - Interview Loop (offers, rounds, results)
    
    /// Result shown on the current interview result card.
    @Published var shownInterviewResult: InterviewResult? = nil
    /// State just before the loop was decided (lets a won appeal undo a fail).
    private var interestBeforeDecision: Int = 0
    private var bestOfferBeforeDecision: CareerOffer? = nil
    
    static func interviewCard(type: String, surgeRaw: String) -> Challenge {
        Challenge(
            id: "\(type)_\(surgeRaw)_\(Int(Date().timeIntervalSince1970 * 1000))",
            title: "",
            description: "",
            type: type,
            companySurge: surgeRaw
        )
    }
    
    /// Companies that can actually run an interview right now (curated questions, or AI to generate them).
    private var interviewableCompanies: [CompanySurge] {
        let canGenerate = !GeminiKeyStore.apiKey.isEmpty
        return CompanySurge.allCases.filter { $0 != .none && (canGenerate || CompanySurgeQuestionBank.hasCuratedQuestions(for: $0)) }
    }
    
    /// Number of rounds a company's loop can support without repeating questions.
    private func roundsAvailable(for surge: CompanySurge) -> Int {
        if !GeminiKeyStore.apiKey.isEmpty { return InterviewRules.maxRounds }
        let curated = CompanySurgeQuestionBank.getQuestions(for: surge).filter { !$0.id.hasSuffix("_generic_1") }.count
        return curated.clamped(1, InterviewRules.maxRounds)
    }
    
    /// Decides whether the next card is an offer, and from which company.
    private func rollForOffer() -> InterviewOffer? {
        guard offerCooldown == 0 else { return nil }
        let chance = InterviewRules.offerChance(interest: heatPercent)
        guard chance > 0, Double.random(in: 0..<1) < chance else { return nil }
        
        let companies = interviewableCompanies
        guard !companies.isEmpty else { return nil }
        let minTier = min(3, 1 + offerDeclines)
        let inZone = companies.filter { $0.allowedZones.contains(currentZone) }
        
        // Prefer this zone's companies at/above the tier floor, then any zone at/above it, then the best available.
        let candidates = inZone.filter { $0.tier >= minTier }.nilIfEmpty
            ?? companies.filter { $0.tier >= minTier }.nilIfEmpty
            ?? companies.filter { $0.tier == companies.map(\.tier).max() }
        guard let company = candidates.randomElement() else { return nil }
        
        return InterviewOffer(surgeRaw: company.rawValue, rounds: roundsAvailable(for: company), isEarly: heatPercent < 100)
    }
    
    /// Player took the offer: start the loop and load round 1.
    func acceptOffer() {
        guard let offer = pendingOffer, offer.surge != .none else { return }
        pendingOffer = nil
        offerDeclines = 0
        activeCompanySurge = offer.surge
        interviewTotalRounds = offer.rounds
        interviewRoundResults = []
        interviewQuestionIds = []
        HapticManager.shared.impact(.heavy)
        saveStateToUserDefaults()
        loadNextChallenge(isImmediate: true)
    }
    
    /// Player chose "keep cooking": interest stays, next offer is a higher tier after a short cooldown.
    func declineOffer() {
        guard pendingOffer != nil else { return }
        pendingOffer = nil
        offerDeclines = min(offerDeclines + 1, 2)
        offerCooldown = InterviewRules.offerCooldownCards
        HapticManager.shared.selection()
        saveStateToUserDefaults()
        loadNextChallenge(isImmediate: true)
    }
    
    #if DEBUG
    /// Settings debug selector: jump straight into (or out of) a company's interview loop.
    func debugStartInterview(_ surge: CompanySurge) {
        pendingOffer = nil
        pendingInterviewResult = nil
        activeCompanySurge = surge
        interviewTotalRounds = surge == .none ? 0 : roundsAvailable(for: surge)
        interviewRoundResults = []
        interviewQuestionIds = []
        saveStateToUserDefaults()
        loadNextChallenge(isImmediate: true)
    }
    #endif
    
    /// Tier the next offer will be at least, if the player declines the current one.
    var nextOfferMinimumTier: Int { min(3, 2 + offerDeclines) }
    
    private func loadInterviewRoundQuestion(completion: @escaping (Challenge) -> Void) {
        let surge = activeCompanySurge
        let record: (Challenge) -> Void = { [weak self] challenge in
            self?.interviewQuestionIds.insert(challenge.id)
            self?.seenSurgeQuestionIds.insert(challenge.id)
            self?.saveStateToUserDefaults()
            completion(challenge)
        }
        let excluded = seenSurgeQuestionIds.union(interviewQuestionIds)
        if let bankChallenge = CompanySurgeQuestionBank.getUnseenQuestion(for: surge, excluding: excluded) {
            record(bankChallenge)
            return
        }
        // Bank exhausted for this company -> AI generation, then a bank repeat (never one from this loop).
        generateAICompanySurgeQuestion(surge: surge) { [weak self] challenge in
            guard let self = self else { return }
            if let challenge = challenge {
                record(challenge)
            } else {
                self.loadCompanyBankChallenge { record($0) }
            }
        }
    }
    
    /// Records the outcome of an interview round and decides the loop once it's settled.
    private func recordInterviewRound(correct: Bool) {
        interviewRoundResults.append(correct)
        let rounds = max(1, interviewTotalRounds)
        guard let passed = InterviewRules.decision(results: interviewRoundResults, rounds: rounds) else { return }
        
        let surge = activeCompanySurge
        interestBeforeDecision = heatPercent
        bestOfferBeforeDecision = bestOffer
        var landed: CareerOffer? = nil
        var isNewBest = false
        if passed {
            // Passing lands a real offer: level from how deep you are, pay from company + level.
            let level = CareerLevel.forZone(currentZone)
            let offer = CareerOffer(surgeRaw: surge.rawValue, level: level,
                                    totalCompK: Career.totalCompK(for: surge, level: level), landedAt: Date())
            landed = offer
            offerHistory.append(offer)
            if offer.totalCompK > (bestOffer?.totalCompK ?? 0) {
                bestOffer = offer
                isNewBest = true
            }
            heatPercent = 0
            interviewsPassed += 1
            updateSWEStats()
            HapticManager.shared.notification(.success)
        } else {
            heatPercent = min(heatPercent, InterviewRules.failInterestFloor)
            HapticManager.shared.notification(.error)
        }
        offerCooldown = InterviewRules.offerCooldownCards
        pendingInterviewResult = InterviewResult(
            surgeRaw: surge.rawValue,
            roundResults: interviewRoundResults,
            totalRounds: rounds,
            passed: passed,
            interestAfter: heatPercent,
            offer: landed,
            isNewBest: isNewBest
        )
    }
    
    /// Called when the result card is about to be shown: leave interview mode.
    private func endInterviewSession() {
        shownInterviewResult = pendingInterviewResult
        pendingInterviewResult = nil
        activeCompanySurge = .none
        interviewTotalRounds = 0
        interviewRoundResults = []
        interviewQuestionIds = []
        saveStateToUserDefaults()
    }   
    // MARK: - Auto-Submit Methods for Question Choice Types
    
    func submitOptionAnswer(selectedIndex: Int) {
        guard !isAnswered, let challenge = currentChallenge else { return }
        let correct = (selectedIndex == (challenge.correctIndex ?? 0))
        selectedOptionIndex = selectedIndex
        finalizeSubmission(correct: correct)
    }
    
    func submitClozeToken(tokenIndex: Int) {
        guard !isAnswered, let challenge = currentChallenge else { return }
        let correct = (tokenIndex == (challenge.correctIndex ?? 0))
        selectedTokenIndex = tokenIndex
        selectedOptionIndex = tokenIndex
        finalizeSubmission(correct: correct)
    }
    
    func submitComplexity(index: Int) {
        guard !isAnswered, let challenge = currentChallenge else { return }
        let correct = (index == (challenge.correctIndex ?? 0))
        selectedOptionIndex = index
        finalizeSubmission(correct: correct)
    }
    
    func submitBugHuntLine(lineIndex: Int) {
        guard !isAnswered, let challenge = currentChallenge else { return }
        let targetLine = challenge.correctLineIndex ?? (challenge.correctIndex ?? 0)
        let correct = (lineIndex == targetLine)
        selectedBugLineIndex = lineIndex
        selectedOptionIndex = lineIndex
        finalizeSubmission(correct: correct)
    }
    
    func submitOrdering(orderedIndices: [Int]) {
        guard !isAnswered, let challenge = currentChallenge else { return }
        let expectedCount = challenge.options?.count ?? 0
        let isComplete = (orderedIndices.count == expectedCount)
        let correct = isComplete && orderedIndices.enumerated().allSatisfy { (idx, val) in val == idx }
        finalizeSubmission(correct: correct)
    }
    
    func submitPartAnswer(partIndex: Int, selectedOption: Int) {
        guard !isAnswered, let challenge = currentChallenge, let parts = challenge.parts, partIndex < parts.count else { return }
        let part = parts[partIndex]
        let correct = (selectedOption == (part.correctIndex ?? 0))
        partAnswersCorrect[partIndex] = correct
        
        if partIndex + 1 < parts.count {
            currentPartIndex = partIndex + 1
        } else {
            let overallCorrect = partAnswersCorrect.values.allSatisfy { $0 }
            finalizeSubmission(correct: overallCorrect)
        }
    }
    
    func submitShortAnswer(text: String) {
        guard !isAnswered, !isAwaitingSelfGrade, let challenge = currentChallenge else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        shortAnswerInput = trimmed
        isEvaluatingAI = true
        
        // Fast-Pass Local Evaluation (Regex / IDK / Pattern match) to save Gemini API trips
        if let localResult = evaluateShortAnswerLocally(challenge: challenge, userAnswer: trimmed) {
            DispatchQueue.main.async {
                self.isEvaluatingAI = false
                self.aiFeedback = localResult.feedback
                self.finalizeSubmission(correct: localResult.correct)
            }
            return
        }
        
        let storedKey = GeminiKeyStore.apiKey
        if !storedKey.isEmpty {
            evaluateShortAnswerGemini(key: storedKey, challenge: challenge, userAnswer: trimmed)
        } else {
            requestSelfGrade(message: "No AI grader configured. Compare with the expected answer and grade yourself.")
        }
    }
    
    /// Couldn't grade automatically: reveal the expected answer and let the player grade themselves once.
    /// Nothing is scored until they pick.
    private func requestSelfGrade(message: String) {
        isEvaluatingAI = false
        aiEvalFailed = true
        aiFeedback = message
        isAwaitingSelfGrade = true
    }
    
    /// One-shot self-grade. Only valid while awaiting a self-grade; can't be flipped afterwards.
    func selfGradeShortAnswer(isCorrect: Bool) {
        guard isAwaitingSelfGrade, !isAnswered else { return }
        isAwaitingSelfGrade = false
        finalizeSubmission(correct: isCorrect)
    }
    
    // MARK: - Dynamic ELO Delta Calculator
    
    private func calculateEloDelta(difficulty: String, isCorrect: Bool) -> Int {
        let diff = difficulty.lowercased()
        
        // 1. Question base Elo rating based on difficulty
        var questionElo: Double = 1000.0
        if diff == "medium" { questionElo = 1400.0 }
        if diff == "hard" { questionElo = 1800.0 }
        
        // 2. Scale question Elo by current zone depth (+150 Elo per zone)
        questionElo += Double(currentZoneIndex * 150)
        
        // 3. Standard FIDE Elo Logistic Win Probability Formula
        let expectedScore = 1.0 / (1.0 + pow(10.0, (questionElo - Double(elo)) / 400.0))
        let actualScore: Double = isCorrect ? 1.0 : 0.0
        
        let K: Double = 32.0
        var eloChange = Int(round(K * (actualScore - expectedScore)))
        
        if isCorrect {
            // Minimum +1 Elo for correct answer to ensure positive feedback
            eloChange = max(1, eloChange)
        } else {
            // Apply 2.0x downward penalty if in RUSTY STATUS
            if isRusty {
                eloChange = min(-15, eloChange * 2)
            } else {
                eloChange = min(-8, eloChange)
            }
        }
        
        return eloChange
    }
    
    // MARK: - Core Finalize Submission Helper
    
    private func finalizeSubmission(correct: Bool) {
        isAnswered = true
        isCorrect = correct
        totalQuestionsAnswered += 1
        
        let diff = currentChallenge?.difficulty ?? "medium"
        let eloDelta = calculateEloDelta(difficulty: diff, isCorrect: correct)
        
        // Update pattern skill matrix and reinforcement verification
        if let challenge = currentChallenge {
            let currentPattern = challenge.pattern ?? "Hash Map"
            let targetNorm = currentPattern.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            
            if !correct {
                consecutiveWrongPerPattern[currentPattern, default: 0] += 1
                // Proactively preload/cache masterclass in background for zero wait
                preloadAIMasterclass(for: currentPattern)
            } else {
                consecutiveWrongPerPattern[currentPattern] = 0
                
                // If user solved a problem in a pattern that was in active reinforcement after a lesson -> Verified learning!
                let wasInReinforcement = patternsInReinforcement.contains(currentPattern) || patternsInReinforcement.contains(where: { $0.lowercased() == targetNorm })
                if wasInReinforcement {
                    patternsInReinforcement.remove(currentPattern)
                    patternsInReinforcement = patternsInReinforcement.filter { $0.lowercased() != targetNorm }
                    statusMessage = "🎯 REINFORCEMENT VERIFIED: \(currentPattern) Concept Mastered!"
                }
            }
            
            if let index = patternStats.firstIndex(where: {
                let statNorm = $0.name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                return statNorm == targetNorm || statNorm.contains(targetNorm) || targetNorm.contains(statNorm)
            }) {
                patternStats[index].totalAnswered += 1
                if correct {
                    patternStats[index].correctCount += 1
                }
            }
        }
        
        HapticManager.shared.answerResult(isCorrect: correct)
        recordSessionAnswer(correct: correct)
        recordReviewOutcome(correct: correct)
        
        // Interview rounds are scored separately: no zone progress/demotion or interest changes mid-loop.
        if isInterviewActive {
            elo = correct ? elo + eloDelta : max(800, elo + eloDelta)
            recordInterviewRound(correct: correct)
            saveStateToUserDefaults()
            return
        }
        
        if offerCooldown > 0 { offerCooldown -= 1 }
        zoneRecentResults.append(correct)
        if zoneRecentResults.count > ZoneMastery.historyCap { zoneRecentResults.removeFirst() }
        
        if correct {
            elo += eloDelta
            
            // Rust Clearance Tracker
            if isRusty {
                consecutiveCorrectToClearRust += 1
                if consecutiveCorrectToClearRust >= 2 {
                    isRusty = false
                    consecutiveCorrectToClearRust = 0
                    statusMessage = "⚡ RUST CLEARED! Standard ELO penalties restored."
                }
            }
            
            heatPercent = min(100, heatPercent + heatIncreaseForCurrentZone) // Build recruiter interest
            
            // Mastery advance: 6 of your last 8 in this zone correct.
            if ZoneMastery.shouldAdvance(zoneRecentResults) && currentZoneIndex < 5 {
                zoneChange = ZoneChange(from: currentZoneIndex, to: currentZoneIndex + 1)
                currentZoneIndex += 1
                currentZone = ZoneType(rawValue: currentZoneIndex) ?? .product
                zoneRecentResults = []
                preloadedAIChallenges.removeAll()
                isPreloadingAIQuestion = false
                HapticManager.shared.zoneTransition()
            }
        } else {
            elo = max(800, elo + eloDelta)
            if isRusty {
                consecutiveCorrectToClearRust = 0 // Reset rust clearance counter on wrong answer
            }
            
            heatPercent = max(0, heatPercent - heatLossForCurrentZone) // Recruiter interest drains
            
            // Struggling demotion: 4 of your last 5 in this zone wrong.
            if ZoneMastery.shouldDemote(zoneRecentResults) && currentZoneIndex > 0 {
                zoneChange = ZoneChange(from: currentZoneIndex, to: currentZoneIndex - 1)
                let oldZone = currentZone
                currentZoneIndex -= 1
                currentZone = ZoneType(rawValue: currentZoneIndex) ?? .product
                zoneRecentResults = []
                preloadedAIChallenges.removeAll()
                isPreloadingAIQuestion = false
                statusMessage = "📉 ZONE DEMOTION: Struggling in \(oldZone.title). Falling back to \(currentZone.title) to rebuild skills!"
                HapticManager.shared.notification(.warning)
            }
        }
        
        updateSWEStats()
        saveStateToUserDefaults()
    }
    
    // MARK: - Gemini Multi-Model Fallback Executor with Current Models
    
    private let geminiModelPriority = [
        "gemini-3.6-flash",
        "gemini-3.5-flash-lite",
        "gemini-3.5-flash",
        "gemini-3.1-flash-lite",
        "gemini-2.5-flash",
        "gemini-2.5-pro",
        "gemini-3.1-flash-live-preview",
        "gemini-2.5-flash-live-preview",
        "gemini-3.1-pro-preview",
        "gemini-flash-latest"
    ]
    
    /// All engine AI calls go through here. Completion is delivered on the main queue.
    private func callGeminiWithFallback(
        apiKey: String,
        prompt: String,
        temperature: Double = 0.7,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        GeminiClient.generate(
            apiKey: apiKey,
            prompt: prompt,
            models: geminiModelPriority,
            temperature: temperature,
            completion: completion
        )
    }
    
    // MARK: - Local Fast-Pass Short Answer Evaluation (Regex & Heuristics)
    
    private struct LocalEvalResult {
        let correct: Bool
        let feedback: String
    }
    
    private func evaluateShortAnswerLocally(challenge: Challenge, userAnswer: String) -> LocalEvalResult? {
        let trimmedAnswer = userAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedAnswer = trimmedAnswer.lowercased()
        
        // 1. Comprehensive Dismissive / IDK / Surrender Regex checks (Zero API call on uncertainty)
        let isSurrender: Bool = {
            // (a) Common acronyms & shorthand
            let acronymsRegex = #"(?i)\b(idk|idrk|idfk|idek|idc|dunno|clueless|unsure|shrug)\b"#
            if normalizedAnswer.range(of: acronymsRegex, options: .regularExpression) != nil {
                return true
            }
            
            // (b) Common uncertainty & surrender phrases
            let phrasesRegex = #"(?i)\b(i\s*don'?t\s*know|don'?t\s*know|do\s*not\s*know|no\s*idea|no\s*clue|have\s*no\s*idea|have\s*no\s*clue|not\s*sure|i'?m\s*not\s*sure|i\s*am\s*not\s*sure|beats\s*me|who\s*knows|i\s*give\s*up|give\s*up|giving\s*up|can'?t\s*remember|cant\s*remember|i\s*forgot|forgot|no\s*clues?)\b"#
            if normalizedAnswer.range(of: phrasesRegex, options: .regularExpression) != nil {
                return true
            }
            
            // (c) Exact short tokens / non-answers / punctuation
            let exactTokensRegex = #"^(pass|skip|next|na|n/a|none|nothing|nil|null|no|\?+|\.+|-+|gg)$"#
            if normalizedAnswer.range(of: exactTokensRegex, options: .regularExpression) != nil {
                return true
            }
            
            return false
        }()
        
        if isSurrender {
            let expected = challenge.expectedOutput ?? challenge.explanation ?? "See explanation below."
            return LocalEvalResult(
                correct: false,
                feedback: "You indicated you're not sure. Take a look at the explanation below to master this concept!\n\n**Expected Solution:** \(expected)"
            )
        }
        
        // 2. Exact output match (predict_output style answers). Whitespace-insensitive, but otherwise exact.
        let squash: (String) -> String = { $0.lowercased().filter { !$0.isWhitespace } }
        if let expected = challenge.expectedOutput, !expected.isEmpty, squash(expected) == squash(trimmedAnswer) {
            return LocalEvalResult(correct: true, feedback: "Correct! \(challenge.explanation ?? "")")
        }
        
        // 3. Pattern-name fast pass. Only fires when the answer names exactly ONE pattern and the
        //    reference answer is about that same single pattern. Shotgun answers that list several
        //    techniques ("hash map two pointers dp...") are deferred to the AI grader / self-grade.
        let patternAliases: [String: [String]] = [
            "hash map": ["hash\\s*maps?", "hash\\s*tables?", "hashmaps?", "dictionar(y|ies)", "dicts?", "maps?"],
            "hash set": ["hash\\s*sets?", "hashsets?", "sets?"],
            "sliding window": ["sliding\\s*windows?", "slidng\\s*window"],
            "two pointers": ["two\\s*pointers?", "2\\s*pointers?", "twopointers?"],
            "binary search": ["binary\\s*search", "bin\\s*search", "binarysearch", "binsearch"],
            "tree traversal": ["tree\\s*traversals?", "in-?order", "pre-?order", "post-?order"],
            "graph bfs/dfs": ["bfs", "dfs", "breadth[\\s-]*first", "depth[\\s-]*first"],
            "dynamic programming": ["dynamic\\s*programming", "dp", "memoi[sz]ation", "tabulation"],
            "backtracking": ["backtrack(ing)?", "back\\s*track(ing)?"],
            "greedy": ["greedy"],
            "trie": ["tries?", "prefix\\s*trees?"],
            "union find": ["union[\\s-]*find", "disjoint\\s*sets?"],
            "heap/priority queue": ["(min|max)?[\\s-]*heaps?", "priority\\s*queues?"],
            "stack/queue": ["stacks?", "queues?", "lifo", "fifo", "deques?"],
            "bloom filter": ["bloom\\s*filters?", "bloomfilters?"]
        ]
        
        func patternsMentioned(in text: String) -> Set<String> {
            var found: Set<String> = []
            for (key, regexes) in patternAliases {
                for rx in regexes where text.range(of: "\\b(\(rx))\\b", options: [.regularExpression, .caseInsensitive]) != nil {
                    found.insert(key)
                    break
                }
            }
            return found
        }
        
        let answerPatterns = patternsMentioned(in: normalizedAnswer)
        guard answerPatterns.count == 1, let namedPattern = answerPatterns.first else { return nil }
        
        let referenceText: String = {
            if let expected = challenge.expectedOutput, !expected.isEmpty { return expected }
            return challenge.pattern ?? ""
        }()
        let referencePatterns = patternsMentioned(in: referenceText.lowercased())
        
        if referencePatterns == [namedPattern] {
            let expl = challenge.explanation ?? ""
            return LocalEvalResult(
                correct: true,
                feedback: "Spot on! You correctly identified the optimal approach: **\(challenge.pattern ?? trimmedAnswer)**.\n\n\(expl)"
            )
        }
        
        return nil
    }

    // MARK: - Gemini AI Short Answer Evaluation
    
    private func evaluateShortAnswerGemini(key: String, challenge: Challenge, userAnswer: String) {
        let promptText = """
        Evaluate this short answer.
        Challenge Title: \(challenge.title)
        Question: \(challenge.description)
        Code Snippet: \(challenge.code ?? "N/A")
        Expected Answer / Reference: \(challenge.expectedOutput ?? challenge.explanation ?? "N/A")
        Candidate Answer: \(userAnswer)
        
        GRADING RUBRIC (be strict but fair, like a real interviewer):
        - Correct = names the right technique/answer AND its key idea (why it works or the core step). Wording, typos and brevity don't matter.
        - Incorrect = wrong technique, a list of several techniques hoping one sticks, vague ("use a data structure"), or right name with a wrong explanation.
        - For exact-output questions, the value must match exactly (ignoring whitespace/formatting).
        - No partial credit: if unsure, mark incorrect and say what was missing.
        
        Respond with JSON ONLY in this exact format:
        {
          "correct": true_or_false,
          "feedback": "Concise 1-2 sentence assessment of the candidate's answer"
        }
        """
        
        callGeminiWithFallback(apiKey: key, prompt: promptText, temperature: 0.1) { result in
            // Ignore late results if the player has already moved to a different card.
            guard self.currentChallenge?.id == challenge.id, !self.isAnswered else { return }
            self.isEvaluatingAI = false
            
            switch result {
            case .success(let responseText):
                let cleanedJson = GeminiClient.stripCodeFences(responseText)
                if let jsonData = cleanedJson.data(using: .utf8),
                   let resObj = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
                   let isCorrect = resObj["correct"] as? Bool {
                    self.aiFeedback = resObj["feedback"] as? String ?? "Evaluation finished."
                    self.finalizeSubmission(correct: isCorrect)
                } else {
                    self.requestSelfGrade(message: "AI grader gave an unclear verdict. Compare with the expected answer and grade yourself.")
                }
                
            case .failure(let error):
                self.requestSelfGrade(message: "AI grader unavailable (\(error.localizedDescription)). Compare with the expected answer and grade yourself.")
            }
        }
    }
    
    // MARK: - AI Audit Helper Parser
    
    private func parseAIAuditResponse(_ responseText: String) -> (userIsRight: Bool, analysis: String) {
        let cleaned = responseText
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let data = cleaned.data(using: .utf8),
           let jsonObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let isRight = jsonObj["userIsActuallyRight"] as? Bool ?? false
            let analysis = jsonObj["analysis"] as? String ?? cleaned
            return (isRight, analysis)
        }
        
        let isRight = cleaned.lowercased().contains("\"userisactuallyright\": true") || cleaned.lowercased().contains("\"userisactuallyright\":true")
        var analysisText = cleaned
        
        if let regex = try? NSRegularExpression(pattern: "\"analysis\"\\s*:\\s*\"([\\s\\S]*?)\"\\s*\\}", options: []),
           let match = regex.firstMatch(in: cleaned, options: [], range: NSRange(location: 0, length: cleaned.utf16.count)),
           let range = Range(match.range(at: 1), in: cleaned) {
            analysisText = String(cleaned[range])
                .replacingOccurrences(of: "\\n", with: "\n")
                .replacingOccurrences(of: "\\\"", with: "\"")
        }
        
        return (isRight, analysisText)
    }
    
    // MARK: - Gemini AI Explain My Choice
    
    func explainChoiceWithAI() {
        guard let challenge = currentChallenge else { return }
        isAnalyzingChoiceAI = true
        aiChoiceAnalysis = nil
        
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else {
            isAnalyzingChoiceAI = false
            aiChoiceAnalysis = "⚠️ No API key configured. Add your Gemini API key in Settings to use AI analysis."
            return
        }
        
        let userChoiceText: String
        if let idx = selectedOptionIndex, let opts = challenge.options, idx >= 0, idx < opts.count {
            userChoiceText = opts[idx]
        } else if !shortAnswerInput.isEmpty {
            userChoiceText = shortAnswerInput
        } else {
            userChoiceText = "Selected option \(selectedOptionIndex ?? 0)"
        }
        
        let correctAnswer: String
        if let opts = challenge.options, let ci = challenge.correctIndex, ci >= 0, ci < opts.count {
            correctAnswer = opts[ci]
        } else {
            correctAnswer = challenge.expectedOutput ?? challenge.explanation ?? "See explanation"
        }
        
        let promptText = """
        Analyze the user's answer choice on this algorithm question.
        
        QUESTION NARRATIVE:
        \(challenge.description)
        
        CODE SNIPPET:
        \(challenge.code ?? "None")
        
        QUESTION TYPE: \(challenge.type)
        EXPECTED CORRECT ANSWER: \(correctAnswer)
        STATIC EXPLANATION: \(challenge.explanation ?? "None")
        
        USER'S CHOSEN ANSWER: \(userChoiceText)
        USER ANSWER IS CURRENTLY CLASSIFIED BY GAME AS: \(isCorrect ? "Correct" : "Incorrect")
        
        TASK:
        1. Explain why the user's choice is \(isCorrect ? "correct" : "incorrect compared to the expected answer").
        2. If the question has a bug/ambiguity making the user's answer valid, set "userIsActuallyRight" to true. Otherwise set to \(isCorrect ? "true" : "false"). Be rigorous — don't side with the user without clear evidence.
        
        Return a JSON object with exactly two keys:
        - "userIsActuallyRight": boolean (true if the question is flawed/ambiguous and the user's answer is valid).
        - "analysis": string (containing your markdown-formatted breakdown/audit with LaTeX math like $O(N)$ where appropriate).
        
        Return ONLY the raw JSON object:
        {
          "userIsActuallyRight": \(isCorrect ? "true" : "false"),
          "analysis": "..."
        }
        """
        
        callGeminiWithFallback(apiKey: storedKey, prompt: promptText) { result in
            DispatchQueue.main.async {
                self.isAnalyzingChoiceAI = false
                
                switch result {
                case .success(let responseText):
                    let (userIsRight, analysis) = self.parseAIAuditResponse(responseText)
                    if userIsRight && !self.isCorrect {
                        self.aiChoiceAnalysis = "🎉 G.A.L.E. Audit Detected a Question Error:\n\n\(analysis)"
                        self.awardContestedCredit()
                    } else {
                        self.aiChoiceAnalysis = analysis
                    }
                    
                case .failure(let err):
                    self.aiChoiceAnalysis = "⚠️ AI Analysis Error: \(err.localizedDescription)"
                }
            }
        }
    }
    
    // MARK: - Gemini AI Dispute Appeal Audit
    
    func submitDisputeAppealWithAI(userReasoning: String) {
        guard let challenge = currentChallenge else { return }
        let reasoning = userReasoning.trimmingCharacters(in: .whitespacesAndNewlines)
        let activeReasoning = reasoning.isEmpty ? "The student believes their selected choice is valid or the question contains an ambiguity or logic error." : reasoning
        
        isSubmittingAppealAI = true
        appealStatusMessage = "Auditing your appeal with G.A.L.E. AI..."
        
        let storedKey = GeminiKeyStore.apiKey
        guard !storedKey.isEmpty else {
            isSubmittingAppealAI = false
            appealStatusMessage = "⚠️ Audit failed: No API key configured. Add your Gemini API key in Settings to file appeals."
            return
        }
        
        let correctAnswer: String
        if let opts = challenge.options, let ci = challenge.correctIndex, ci >= 0, ci < opts.count {
            correctAnswer = opts[ci]
        } else {
            correctAnswer = challenge.expectedOutput ?? challenge.explanation ?? "See explanation"
        }
        
        let userChoiceText: String
        if let idx = selectedOptionIndex, let opts = challenge.options, idx >= 0, idx < opts.count {
            userChoiceText = opts[idx]
        } else if !shortAnswerInput.isEmpty {
            userChoiceText = shortAnswerInput
        } else {
            userChoiceText = "Selected option \(selectedOptionIndex ?? 0)"
        }
        
        let promptText = """
        A student is contesting their incorrect answer. They believe the question has a flaw or their answer is actually valid.
        
        QUESTION NARRATIVE:
        \(challenge.description)
        
        CODE SNIPPET:
        \(challenge.code ?? "None")
        
        QUESTION TYPE: \(challenge.type)
        EXPECTED CORRECT ANSWER: \(correctAnswer)
        STATIC EXPLANATION: \(challenge.explanation ?? "None")
        
        USER'S CHOSEN ANSWER: \(userChoiceText)
        USER ANSWER IS CURRENTLY CLASSIFIED BY GAME AS: Incorrect
        
        STUDENT'S EXPLANATION/ARGUMENT:
        "\(activeReasoning)"
        
        TASK: Strict adversarial audit.
        1. If the question has a bug/error/ambiguity making the user's answer valid, set "userIsActuallyRight" to true and explain the flaw.
        2. If the user is wrong and the question is correct, set "userIsActuallyRight" to false and explain why. Be rigorous — don't side with the user out of politeness.
        
        Return a JSON object with exactly two keys:
        - "userIsActuallyRight": boolean (true if the question is flawed/ambiguous and the user's answer is valid).
        - "analysis": string (containing your markdown-formatted breakdown/audit).
        
        Return ONLY the raw JSON object:
        {
          "userIsActuallyRight": false,
          "analysis": "..."
        }
        """
        
        callGeminiWithFallback(apiKey: storedKey, prompt: promptText) { result in
            DispatchQueue.main.async {
                self.isSubmittingAppealAI = false
                
                switch result {
                case .success(let responseText):
                    let (userIsRight, analysis) = self.parseAIAuditResponse(responseText)
                    if userIsRight {
                        self.appealStatusMessage = "🎉 Appeal GRANTED:\n\n\(analysis)"
                        self.awardContestedCredit()
                    } else {
                        self.appealStatusMessage = "❌ Audit Unsuccessful:\n\n\(analysis)"
                    }
                    
                case .failure(let err):
                    self.appealStatusMessage = "⚠️ Audit Failed: \(err.localizedDescription)"
                }
            }
        }
    }
    
    private func awardContestedCredit() {
        guard !wasContestedCreditAwarded else { return }
        wasContestedCreditAwarded = true
        isCorrect = true
        elo += 25
        
        // Appeal won on an interview round: count the round as passed and re-decide the loop.
        if (isInterviewActive || pendingInterviewResult != nil), interviewRoundResults.last == false {
            if let decided = pendingInterviewResult {
                // Undo the failed decision so it can be re-evaluated with the corrected round.
                if decided.passed {
                    interviewsPassed -= 1
                    bestOffer = bestOfferBeforeDecision
                    if !offerHistory.isEmpty { offerHistory.removeLast() }
                }
                heatPercent = interestBeforeDecision
                pendingInterviewResult = nil
            }
            interviewRoundResults.removeLast()
            recordInterviewRound(correct: true)
        }
        
        if let challenge = currentChallenge {
            let currentPattern = challenge.pattern ?? "Hash Map"
            if let index = patternStats.firstIndex(where: { $0.name.lowercased() == currentPattern.lowercased() || currentPattern.lowercased().contains($0.name.lowercased()) }) {
                patternStats[index].correctCount += 1
            }
        }
        
        HapticManager.shared.answerResult(isCorrect: true)
        updateSWEStats()
        saveStateToUserDefaults()
    }
    
    func testGeminiAPIKey(_ key: String) {
        let cleanKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanKey.isEmpty else {
            apiKeyHealth = .unhealthy
            return
        }
        
        apiKeyHealth = .testing
        
        callGeminiWithFallback(apiKey: cleanKey, prompt: "Respond with JSON: {\"status\": \"ok\"}") { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self.apiKeyHealth = .healthy
                case .failure:
                    self.apiKeyHealth = .unhealthy
                }
            }
        }
    }
    
    func advanceToNextQuestion() {
        HapticManager.shared.swipeCommit()
        loadNextChallenge()
    }
}
