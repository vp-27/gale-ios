import Foundation

/// Static zone question bank loaded from `QuestionBank.json` in the app bundle.
/// The JSON is keyed by zone index ("0"..."5"); each value is an array of challenges.
enum QuestionBank {
    private static let questionsByZone: [Int: [Challenge]] = {
        guard let url = Bundle.main.url(forResource: "QuestionBank", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            assertionFailure("QuestionBank.json missing from app bundle")
            return [:]
        }
        do {
            let raw = try JSONDecoder().decode([String: [Challenge]].self, from: data)
            var result: [Int: [Challenge]] = [:]
            for (key, challenges) in raw {
                guard let zone = Int(key) else { continue }
                result[zone] = challenges.map { $0.sanitizedForAntiLeak() }
            }
            return result
        } catch {
            assertionFailure("QuestionBank.json failed to decode: \(error)")
            return [:]
        }
    }()

    /// Questions for a zone, falling back to zone 0 when a zone has none.
    static func questions(forZone zoneIndex: Int) -> [Challenge] {
        if let questions = questionsByZone[zoneIndex], !questions.isEmpty {
            return questions
        }
        return questionsByZone[0] ?? []
    }

    static func question(withId id: String) -> Challenge? {
        for questions in questionsByZone.values {
            if let match = questions.first(where: { $0.id == id }) {
                return match
            }
        }
        return nil
    }
    
    static var allQuestions: [Challenge] {
        questionsByZone.keys.sorted().flatMap { questionsByZone[$0] ?? [] }
    }
}
