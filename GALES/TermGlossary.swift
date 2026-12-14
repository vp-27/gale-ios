import SwiftUI

/// One-line explanations of terms a beginner meets in the first questions.
/// Each term is explained the first few times it appears, then never again.
enum TermGlossary {
    static let countsKey = "gales_term_hint_counts"
    static let timesToShow = 3

    /// Ordered so longer, more specific terms win (e.g. "O(n log n)" before "O(n)").
    static let terms: [(key: String, match: [String], meaning: String)] = [
        ("O(n log n)", ["o(n log n)", "o(nlogn)"], "about n × log n steps; what good sorting costs."),
        ("O(n²)", ["o(n²)", "o(n^2)", "o(n*n)"], "work grows with n × n, like comparing every pair with two loops."),
        ("O(log n)", ["o(log n)", "o(logn)"], "work grows very slowly; each step cuts the problem in half."),
        ("O(1)", ["o(1)"], "constant time: the work doesn't grow as the input grows."),
        ("O(n)", ["o(n)"], "linear: the work grows in step with the input size."),
        ("hash map", ["hash map", "hashmap", "hash table", "dictionary"], "stores key → value pairs with near-instant lookups by key."),
        ("hash set", ["hash set", "hashset"], "a set of keys with a near-instant \"is it here?\" check."),
        ("in-place", ["in-place", "in place"], "changes the array itself instead of building a copy."),
        ("two pointers", ["two pointers", "two-pointer"], "two indexes moving through the data, often from both ends inward."),
        ("sliding window", ["sliding window", "rolling"], "a range [left, right] that moves across the data, updated as it slides."),
        ("binary search", ["binary search"], "repeatedly halve a sorted range to find something fast."),
        ("stack", ["stack"], "last in, first out, like a pile of plates."),
        ("queue", ["queue"], "first in, first out, like a line at a shop."),
        ("subarray", ["subarray", "contiguous"], "a slice of consecutive elements, with no gaps."),
        ("substring", ["substring"], "a slice of consecutive characters in a string.")
    ]

    static func counts() -> [String: Int] {
        UserDefaults.standard.dictionary(forKey: countsKey) as? [String: Int] ?? [:]
    }

    /// The first term in `text` the player hasn't been shown enough times yet.
    static func hint(for text: String) -> (key: String, meaning: String)? {
        let lower = text.lowercased()
        let seen = counts()
        for term in terms where (seen[term.key] ?? 0) < timesToShow {
            if term.match.contains(where: { lower.contains($0) }) { return (term.key, term.meaning) }
        }
        return nil
    }

    static func markShown(_ key: String) {
        var c = counts()
        c[key, default: 0] += 1
        UserDefaults.standard.set(c, forKey: countsKey)
    }
}

/// Small "new term" line under a question.
struct TermHintView: View {
    let challenge: Challenge
    let color: Color
    @State private var hint: (key: String, meaning: String)? = nil

    var body: some View {
        VStack(spacing: 0) {
            if let hint {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: "book.fill")
                        .font(.system(size: 12, weight: .bold))
                    (Text(hint.key).bold() + Text(": " + hint.meaning))
                        .font(.system(size: 14))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundColor(color)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.10)))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("New term. \(hint.key): \(hint.meaning)")
            } else {
                // Zero-size placeholder so onAppear still fires when there's no hint yet.
                Color.clear.frame(height: 0)
            }
        }
        .onAppear {
            // Pick once per card so the hint doesn't change while answering.
            guard hint == nil else { return }
            // Only the question text: explaining a term that appears in one option would point at that option.
            let text = [challenge.description, challenge.code ?? ""].joined(separator: " ")
            if let h = TermGlossary.hint(for: text) {
                hint = h
                TermGlossary.markShown(h.key)
            }
        }
    }
}
