import Foundation
import Security

// MARK: - Gemini API Key Storage (Keychain)

/// Stores the user's Gemini API key in the Keychain.
/// Transparently migrates keys saved by older builds in UserDefaults.
enum GeminiKeyStore {
    private static let service = "com.vpstudios.gales.gemini"
    private static let account = "gemini_api_key"
    private static let legacyDefaultsKey = "gemini_api_key"

    private static let lock = NSLock()
    private static var cachedKey: String?

    /// Trimmed API key, or an empty string when none is configured.
    static var apiKey: String {
        lock.lock()
        defer { lock.unlock() }
        if let cachedKey { return cachedKey }
        migrateLegacyKeyIfNeeded()
        let key = readFromKeychain()
        cachedKey = key
        return key
    }

    static func save(_ key: String) {
        lock.lock()
        defer { lock.unlock() }
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        writeToKeychain(trimmed)
        cachedKey = trimmed
    }

    private static func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    private static func readFromKeychain() -> String {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8) else {
            return ""
        }
        return key
    }

    private static func writeToKeychain(_ key: String) {
        SecItemDelete(baseQuery() as CFDictionary)
        guard !key.isEmpty, let data = key.data(using: .utf8) else { return }
        var attributes = baseQuery()
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(attributes as CFDictionary, nil)
    }

    private static func migrateLegacyKeyIfNeeded() {
        let defaults = UserDefaults.standard
        guard let legacy = defaults.string(forKey: legacyDefaultsKey) else { return }
        let trimmed = legacy.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            writeToKeychain(trimmed)
        }
        defaults.removeObject(forKey: legacyDefaultsKey)
    }
}

// MARK: - Gemini REST Client

enum GeminiError: LocalizedError {
    case noKey
    case invalidKey
    case offline
    case exhausted

    var errorDescription: String? {
        switch self {
        case .noKey: return "No API key configured."
        case .invalidKey: return "The Gemini API key was rejected."
        case .offline: return "No network connection."
        case .exhausted: return "All Gemini models are rate limited or unavailable."
        }
    }
}

enum GeminiClient {
    /// Per-request timeout. Keeps a dead model from hanging the feed.
    private static let requestTimeout: TimeInterval = 20

    /// Calls Gemini, falling back through `models` on rate limits / server errors / bad output.
    /// Stops immediately on an invalid key or when offline.
    /// The completion is ALWAYS delivered on the main queue.
    static func generate(
        apiKey: String,
        prompt: String,
        models: [String],
        temperature: Double = 0.7,
        maxOutputTokens: Int = 1500,
        maxAttempts: Int = 4,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        let finish: (Result<String, Error>) -> Void = { result in
            DispatchQueue.main.async { completion(result) }
        }

        let cleanKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanKey.isEmpty else {
            finish(.failure(GeminiError.noKey))
            return
        }

        attempt(
            modelIndex: 0,
            attemptsLeft: min(maxAttempts, models.count),
            apiKey: cleanKey,
            prompt: prompt,
            models: models,
            temperature: temperature,
            maxOutputTokens: maxOutputTokens,
            finish: finish
        )
    }

    private static func attempt(
        modelIndex: Int,
        attemptsLeft: Int,
        apiKey: String,
        prompt: String,
        models: [String],
        temperature: Double,
        maxOutputTokens: Int,
        finish: @escaping (Result<String, Error>) -> Void
    ) {
        guard attemptsLeft > 0, modelIndex < models.count else {
            finish(.failure(GeminiError.exhausted))
            return
        }

        let next: () -> Void = {
            attempt(
                modelIndex: modelIndex + 1,
                attemptsLeft: attemptsLeft - 1,
                apiKey: apiKey,
                prompt: prompt,
                models: models,
                temperature: temperature,
                maxOutputTokens: maxOutputTokens,
                finish: finish
            )
        }

        let model = models[modelIndex]
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else {
            next()
            return
        }

        let payload: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ],
            "generationConfig": [
                "temperature": temperature,
                "topP": 0.95,
                "maxOutputTokens": maxOutputTokens,
                "responseMimeType": "application/json"
            ]
        ]

        var request = URLRequest(url: url, timeoutInterval: requestTimeout)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        // Send the key as a header rather than in the URL so it doesn't end up in logs.
        request.addValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let urlError = error as? URLError {
                switch urlError.code {
                case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .dataNotAllowed:
                    finish(.failure(GeminiError.offline))
                default:
                    next()
                }
                return
            }

            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let bodyText = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""

            if status == 401 || status == 403 || (status == 400 && bodyText.localizedCaseInsensitiveContains("api key")) {
                finish(.failure(GeminiError.invalidKey))
                return
            }

            guard status == 200,
                  let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let candidates = json["candidates"] as? [[String: Any]],
                  let content = candidates.first?["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let text = parts.first?["text"] as? String else {
                #if DEBUG
                print("Gemini model '\(model)' failed (HTTP \(status)). Trying next model...")
                #endif
                next()
                return
            }

            finish(.success(text))
        }.resume()
    }

    /// Strips markdown code fences that models sometimes wrap JSON in.
    static func stripCodeFences(_ text: String) -> String {
        text.replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
