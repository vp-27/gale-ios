import SwiftUI

/// Single source of truth for text sizes on question cards.
/// Sized for a full-screen, one-card-at-a-time phone feed (bigger than a typical list UI).
enum CardType {
    /// Question prompt / scenario text.
    static let prompt: CGFloat = 19
    /// Answer options, cloze tokens, short-answer input.
    static let option: CGFloat = 17
    /// Explanations, AI feedback, multi-part follow-ups.
    static let body: CGFloat = 16
    /// Code blocks and bug-hunt lines (monospaced reads larger, so it stays smaller).
    static let code: CGFloat = 14
    /// Section labels ("EXPLANATION", "BUG HUNT", ...).
    static let label: CGFloat = 11
}
