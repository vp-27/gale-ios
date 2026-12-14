# GALE for iOS

**Gamified Algorithm Learning Engine** — a native SwiftUI app for practicing algorithms in short, swipeable sessions.

GALE combines structured interview questions with a progression system, spaced reviews, lessons, and optional LLM-assisted feedback. This repository is the **native iOS implementation**. The companion [GALE web/PWA project](https://github.com/vp-27/gale-web) is maintained separately.

## What it does

- **Algorithm practice:** Question cards and explanations organized across six learning zones.
- **Progression:** Mastery, skill ratings, review scheduling, and daily-session streaks.
- **Interview game loop:** Recruiter-interest meters, company-themed interview rounds, and simulated career offers. Companies and compensation are fictional game mechanics, not actual recruiting opportunities. Company names and logos are illustrative identifiers only; GALE is not affiliated with or endorsed by those organizations. Company marks belong to their respective owners and are not covered by this repository's MIT license. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details.
- **Lessons and review:** Concept explanations and follow-up practice tied to missed questions.
- **Optional AI:** A user-provided Gemini API key enables AI-assisted interactions. Core practice works without a key.

## Built with

Swift · SwiftUI · Foundation · Apple Keychain · Gemini REST API (optional)

Game logic is implemented in [`GameEngine.swift`](GALES/GameEngine.swift), [`Progression.swift`](GALES/Progression.swift), and [`InterviewLoop.swift`](GALES/InterviewLoop.swift). The [question banks](GALES/QuestionBank.json) and lesson content are included in the project; no hosted backend or account is required.

The Gemini key is saved in the device Keychain by [`GeminiClient.swift`](GALES/GeminiClient.swift), rather than committed to the repository. When an AI feature is used, the relevant prompt and submitted answer are sent directly to Google's Gemini API with the key in the `x-goog-api-key` header; no GALE application server receives them. API usage is optional and subject to Google's quotas and terms.

## Run

Open `GALES.xcodeproj` in Xcode on macOS, select a compatible iOS simulator or device, and build the `GALES` target. The Xcode project currently targets **iOS 26.2 or newer**.

The shared Xcode project does not hard-code a developer team. For device deployment, select your own Apple Developer Team under **Signing & Capabilities** in Xcode; no signing credentials are committed.

## Keeping the web version aligned

The web repository has a Swift-content synchronization script and native-parity test fixtures. The native source is the reference for the progression and interview rules; the separate PWA reproduces those behaviors in JavaScript.

If you change native game rules or question content, check the web repository's [sync and test instructions](https://github.com/vp-27/gale-web#native-parity) before calling the implementations equivalent. The web sync script expects this repository to be checked out as `../GALES` beside the web project, or you can pass this repository's `GALES/` source directory explicitly.
