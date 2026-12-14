import Foundation

// MARK: - Progression model
//
// Each progression system has exactly one job:
//  - Zone    = difficulty + setting. Move up on mastery, down when clearly struggling.
//  - ELO     = hidden skill estimate. Picks question difficulty; never shown as a score to grind.
//  - Career  = title + pay, earned ONLY by passing interviews (your best offer so far).
//  - Session = 10 cards with a summary; finishing one a day keeps the streak alive.
//  - Reviews = missed questions come back on a schedule (spaced repetition).

// MARK: Zone mastery

enum ZoneMastery {
    /// Advance: `required` correct among your last `window` answers in this zone.
    static let window = 8
    static let required = 6
    /// Demote: at most `struggleMaxCorrect` correct among your last `struggleWindow` answers.
    static let struggleWindow = 5
    static let struggleMaxCorrect = 1
    static let historyCap = 10

    static func correctInWindow(_ results: [Bool], size: Int = window) -> Int {
        results.suffix(size).filter { $0 }.count
    }

    static func shouldAdvance(_ results: [Bool]) -> Bool {
        correctInWindow(results) >= required
    }

    static func shouldDemote(_ results: [Bool]) -> Bool {
        results.count >= struggleWindow && correctInWindow(results, size: struggleWindow) <= struggleMaxCorrect
    }
}

struct ZoneChange: Equatable {
    let id = UUID()
    let from: Int
    let to: Int
    var isUp: Bool { to > from }
    var zone: ZoneType { ZoneType(rawValue: to) ?? .product }
    /// e.g. "Cloud zone reached · interviews now L4"
    var message: String {
        let level = CareerLevel.forZone(zone).code
        return isUp ? "\(zone.title) zone reached · interviews now \(level)"
                    : "Back to \(zone.title) to rebuild · interviews at \(level)"
    }
}

// MARK: Career (title + pay from offers)

enum CareerLevel: Int, Codable, Comparable {
    case l3 = 3, l4, l5, l6

    static func < (a: CareerLevel, b: CareerLevel) -> Bool { a.rawValue < b.rawValue }

    /// Interview level is set by how deep you are when you pass it.
    static func forZone(_ zone: ZoneType) -> CareerLevel {
        switch zone {
        case .product, .data: return .l3
        case .cloud, .ai: return .l4
        case .quant: return .l5
        case .terminal: return .l6
        }
    }

    var title: String {
        switch self {
        case .l3: return "New Grad"
        case .l4: return "SWE II"
        case .l5: return "Senior"
        case .l6: return "Staff"
        }
    }

    var code: String { "L\(rawValue)" }
}

struct CareerOffer: Codable, Equatable {
    let surgeRaw: String
    let level: CareerLevel
    /// Approximate first-year total compensation in thousands of USD.
    let totalCompK: Int
    let landedAt: Date

    var surge: CompanySurge { CompanySurge(rawValue: surgeRaw) ?? .none }
    var formattedComp: String { Career.formatComp(totalCompK) }
}

enum Career {
    /// Rough US total comp (base + stock + bonus), thousands of USD, for L3...L6.
    /// Ballpark levels.fyi-style figures; fine for a game, not salary advice.
    static func totalCompK(for surge: CompanySurge, level: CareerLevel) -> Int {
        let table: [Int]
        switch surge {
        case .citadel, .janeStreet:
            table = [400, 550, 750, 1000]          // quant firms
        case .openai, .anthropic:
            table = [250, 380, 550, 850]           // frontier AI labs
        case .google, .meta, .netflix, .stripe, .apple:
            table = [190, 270, 390, 580]
        case .amazon, .microsoft, .blackrock, .bloomberg, .robinhood, .databricks, .snowflake, .uber, .airbnb:
            table = [170, 235, 330, 470]
        default:
            table = [140, 190, 260, 370]
        }
        return table[level.rawValue - 3]
    }

    static func formatComp(_ k: Int) -> String {
        if k >= 1000 {
            let m = Double(k) / 1000
            return m == m.rounded() ? "$\(Int(m))M" : String(format: "$%.1fM", m)
        }
        return "$\(k)k"
    }
}

// MARK: Sessions

enum SessionRules {
    /// Answered questions per session (lessons/offers/results don't count).
    static let length = 10
}

struct SessionPatternTally: Codable, Equatable {
    var correct: Int = 0
    var total: Int = 0
}

struct SessionSummary: Codable, Equatable {
    let correct: Int
    let total: Int
    let patterns: [String: SessionPatternTally]
    let interestBefore: Int
    let interestAfter: Int
    let zoneBefore: Int
    let zoneAfter: Int
    let zoneMasteryCorrect: Int
    let streak: Int
    /// True if this was the first session finished today (streak extended).
    let extendedStreak: Bool
    let reviewsDueSoon: Int
    let weakestPattern: String?
}

// MARK: Spaced-repetition reviews

/// A missed question scheduled to come back.
/// Stage 0: back after a few cards. Stage 1: tomorrow. Stage 2: in 3 days. Then graduated.
struct ReviewItem: Codable {
    let questionId: String
    var stage: Int
    /// Copy of the question for ones not in a static bank (AI-generated), so they survive relaunches.
    var snapshot: Challenge? = nil
    /// Stage 0 only: due once `totalQuestionsAnswered` reaches this.
    var dueAfterAnswerCount: Int
    /// Stage 1+: due on/after this date.
    var dueDate: Date?

    static let cardsUntilFirstReview = 5
    /// Delay (days) before stage 1 and stage 2 reviews.
    static let stageDelaysDays = [1, 3]
    /// Correct at this stage = graduated (removed).
    static let finalStage = 2

    func isDue(answerCount: Int, now: Date = Date()) -> Bool {
        if stage == 0 { return answerCount >= dueAfterAnswerCount }
        guard let dueDate else { return true }
        return now >= dueDate
    }

    static func startOfDay(inDays days: Int, from now: Date = Date()) -> Date {
        let cal = Calendar.current
        return cal.date(byAdding: .day, value: days, to: cal.startOfDay(for: now)) ?? now
    }
}

// MARK: Pattern icons

enum PatternCatalog {
    /// SF Symbol for each pattern (cards, session summaries, skill map, lessons).
    static func symbol(for pattern: String) -> String {
        let p = pattern.lowercased()
        if p.contains("big-o") { return "chart.line.uptrend.xyaxis" }
        if p.contains("hash") { return "number.square" }
        if p.contains("two pointer") { return "arrow.left.and.right" }
        if p.contains("sliding") || p.contains("window") { return "rectangle.split.3x1" }
        if p.contains("binary search") { return "magnifyingglass" }
        if p.contains("stack") || p.contains("queue") { return "square.stack.3d.up" }
        if p.contains("linked") { return "link" }
        if p.contains("trie") { return "text.word.spacing" }
        if p.contains("tree") { return "tree" }
        if p.contains("union") { return "circle.grid.cross" }
        if p.contains("topolog") { return "arrow.triangle.branch" }
        if p.contains("graph") || p.contains("bfs") || p.contains("dfs") { return "point.3.connected.trianglepath.dotted" }
        if p.contains("dynamic") || p == "dp" { return "tablecells" }
        if p.contains("greedy") { return "bolt" }
        if p.contains("sort") { return "arrow.up.arrow.down" }
        if p.contains("heap") || p.contains("priority") { return "triangle" }
        if p.contains("backtrack") { return "arrow.uturn.backward" }
        if p.contains("divide") { return "square.split.2x2" }
        if p.contains("bit") { return "01.square" }
        if p.contains("interval") { return "calendar.day.timeline.left" }
        if p.contains("math") || p.contains("geometry") { return "function" }
        if p.contains("system") { return "server.rack" }
        return "puzzlepiece"
    }
}
