import Foundation

// MARK: - Recruiter Interest -> Offer -> Interview Loop
//
// Recruiter interest (`heatPercent`) fills with correct answers and drains with wrong ones.
//  - Below 50%: no offers.
//  - 50–99%: small per-card chance of an early offer, rising to ~20% near the top.
//  - 100%: the next card is a guaranteed offer.
// An offer card lets the player take the interview now or "keep cooking" (bar stays where it is,
// the next offer comes from a higher tier after a short cooldown).
// An interview is 1–3 rounds of that company's questions. Pass = every round in a 1–2 round loop,
// or 2 of 3 in a 3-round loop; the loop ends early once passing is impossible.
// Pass: lands an offer (level from zone, pay from company) and interest resets to 0.
// Fail: interest drops to 50%.

enum InterviewRules {
    static let earlyOfferThreshold = 50
    static let maxEarlyOfferChance = 0.20
    static let failInterestFloor = 50
    /// Cards that must be answered after declining (or finishing) before another offer can appear.
    static let offerCooldownCards = 3
    static let maxRounds = 3

    /// Chance that the next card is an offer, given current interest.
    static func offerChance(interest: Int) -> Double {
        if interest >= 100 { return 1 }
        guard interest > earlyOfferThreshold else { return 0 }
        return Double(interest - earlyOfferThreshold) / Double(100 - earlyOfferThreshold) * maxEarlyOfferChance
    }

    /// Rounds needed to pass a loop of `rounds` rounds.
    static func roundsNeededToPass(_ rounds: Int) -> Int {
        rounds >= 3 ? rounds - 1 : rounds
    }

    /// nil while the loop is still undecided; otherwise whether it was passed.
    /// The loop ends early as soon as passing becomes impossible.
    static func decision(results: [Bool], rounds: Int) -> Bool? {
        let rounds = max(1, rounds)
        let losses = results.filter { !$0 }.count
        let allowedMisses = rounds - roundsNeededToPass(rounds)
        if losses > allowedMisses { return false }
        if results.count >= rounds { return true }
        return nil
    }
}

struct InterviewOffer: Codable, Equatable {
    let surgeRaw: String
    let rounds: Int
    /// True if this offer came early (before the bar was full).
    let isEarly: Bool

    var surge: CompanySurge { CompanySurge(rawValue: surgeRaw) ?? .none }
}

struct InterviewResult: Codable, Equatable {
    let surgeRaw: String
    let roundResults: [Bool]
    let totalRounds: Int
    let passed: Bool
    let interestAfter: Int
    /// Offer landed by passing (nil on fail).
    var offer: CareerOffer? = nil
    /// Passing beat the previous best offer.
    var isNewBest: Bool? = nil

    var surge: CompanySurge { CompanySurge(rawValue: surgeRaw) ?? .none }
}

extension Challenge {
    static let interviewOfferType = "interview_offer"
    static let interviewResultType = "interview_result"
    static let sessionSummaryType = "session_summary"

    var isInterviewOffer: Bool { type == Challenge.interviewOfferType }
    var isInterviewResult: Bool { type == Challenge.interviewResultType }
    var isSessionSummary: Bool { type == Challenge.sessionSummaryType }
    /// Offer/result/summary cards are part of the feed but aren't questions.
    var isInterviewCard: Bool { isInterviewOffer || isInterviewResult || isSessionSummary }
}

extension Int {
    func clamped(_ lower: Int, _ upper: Int) -> Int { Swift.min(Swift.max(self, lower), upper) }
}

extension Array {
    var nilIfEmpty: [Element]? { isEmpty ? nil : self }
}
