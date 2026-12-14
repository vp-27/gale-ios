import Foundation
import SwiftUI
import Combine

// MARK: - Analogy Data Model

struct AnalogyItem: Identifiable, Codable, Equatable {
    /// Stable across launches (derived from the hook) so "already seen" history can be persisted.
    var id: String { "analogy:" + hook.lowercased() }
    let emoji: String
    let tag: String          // Clean concept tag e.g. "HASH MAPS & O(1)", "STACKS & QUEUES"
    let hook: String         // Relatable daily life hook e.g. "Why your kitchen spice rack is O(1)..."
    let explanation: String  // 1-2 sentence crisp explanation connecting daily life to CS
    var zoneName: String? = nil
    var surgeName: String? = nil
    
    enum CodingKeys: String, CodingKey {
        case emoji, tag, hook, explanation, zoneName, surgeName
    }
}

// MARK: - Analogy Manager & Preloader Engine

final class AnalogyManager: ObservableObject {
    static let shared = AnalogyManager()
    
    @Published var currentItem: AnalogyItem
    @Published var displayedPool: [AnalogyItem] = []
    
    private var deckQueue: [AnalogyItem] = []
    private var seenIds: Set<String> = []
    private var dynamicCacheByContext: [String: [AnalogyItem]] = [:]
    private var isGeneratingAI: Bool = false
    
    // Model fallback priority for dirt-cheap, ultra-fast generation
    private let cheapModelPriority = [
        "gemma-4-26b-a4b-it",
        "gemini-3.1-flash-lite",
        "gemini-3.5-flash-lite",
        "gemini-2.5-flash-lite",
        "gemini-2.0-flash-lite",
        "gemini-2.5-flash",
        "gemini-3.6-flash"
    ]
    
    // MARK: - 30 Curated Super-Relatable Baseline Analogies
    
    static let baselineAnalogies: [AnalogyItem] = [
        // 1. Hash Maps
        AnalogyItem(
            emoji: "🧂",
            tag: "HASH MAPS & O(1)",
            hook: "Why your kitchen spice rack is O(1)...",
            explanation: "Labeling jars alphabetically forces you to search through them, but keeping salt in the exact same spot on the stove lets your hand grab it in O(1) time without looking."
        ),
        // 2. Pancake Sorting
        AnalogyItem(
            emoji: "🥞",
            tag: "PANCAKE SORTING",
            hook: "Flipping breakfast by size...",
            explanation: "In 1979, Bill Gates co-authored a famous math paper calculating the minimum spatula flips needed to sort a messy pancake stack with the biggest pancake on the bottom."
        ),
        // 3. Stacks vs Queues
        AnalogyItem(
            emoji: "☕️",
            tag: "STACKS & QUEUES",
            hook: "Coffee shop lines vs dirty dishes...",
            explanation: "The customer line is FIFO (Queue) — first in, first out. But the dish sink is LIFO (Stack) — the last greasy mug dumped on top gets washed first!"
        ),
        // 4. Dynamic Programming
        AnalogyItem(
            emoji: "🧠",
            tag: "DYNAMIC PROGRAMMING",
            hook: "Remembering what 1 + 1 + 1 is...",
            explanation: "If you write '1 + 1 + 1' on paper, you count to 3. If someone adds another '+ 1', you don't recount from scratch — you remember 3 and say 4. That's memoization!"
        ),
        // 5. Binary Search
        AnalogyItem(
            emoji: "📖",
            tag: "BINARY SEARCH",
            hook: "Opening a dictionary right down the middle...",
            explanation: "When searching for 'Mango', you don't read every page from 'A'. You split the book in half, discard 500 pages instantly, and repeat in logarithmic time."
        ),
        // 6. Cache Locality
        AnalogyItem(
            emoji: "📚",
            tag: "CACHE LOCALITY",
            hook: "Why your desk is messier than your bookshelf...",
            explanation: "Keeping the 3 notebooks you're studying open on your desk is L1 Cache. Walking across the room to fetch a textbook from the shelf is reading from RAM."
        ),
        // 7. Garbage Collection
        AnalogyItem(
            emoji: "🧹",
            tag: "GARBAGE COLLECTION",
            hook: "The roommate who cleans on Sundays...",
            explanation: "Instead of washing every single spoon the second you finish eating, modern runtimes let discarded memory pile up until the background cleaner sweeps through."
        ),
        // 8. Topological Sort
        AnalogyItem(
            emoji: "🧦",
            tag: "TOPOLOGICAL SORT",
            hook: "Getting dressed in the morning...",
            explanation: "You can't put on shoes before socks, or a jacket before a shirt. Topological sort is the algorithm that sequences tasks with strict dependency orders."
        ),
        // 9. Two Pointers
        AnalogyItem(
            emoji: "🌉",
            tag: "TWO POINTERS",
            hook: "Meeting in the middle of a bridge...",
            explanation: "Instead of one person walking all the way across and checking every plank, two people walking inward from opposite ends meet in half the time."
        ),
        // 10. Sliding Window
        AnalogyItem(
            emoji: "🔍",
            tag: "SLIDING WINDOW",
            hook: "Moving a magnifying glass over a receipt...",
            explanation: "To find the highest 3-item streak on a receipt, don't re-add from scratch. Just slide your view: add the new item entering and subtract the one leaving."
        ),
        // 11. Consistent Hashing
        AnalogyItem(
            emoji: "🪑",
            tag: "CONSISTENT HASHING",
            hook: "Adding a chair to a circular dinner table...",
            explanation: "In standard hashing, adding a new server reshuffles everything. In consistent hashing, pulling up an extra chair only asks your immediate neighbors to scoot over."
        ),
        // 12. Bloom Filters
        AnalogyItem(
            emoji: "🪪",
            tag: "BLOOM FILTERS",
            hook: "The nightclub bouncer with a photographic memory...",
            explanation: "If the bouncer says 'You're definitely NOT on the guest list', they're 100% right. But if they say 'Maybe', you still have to verify with the manager."
        ),
        // 13. TCP Handshake
        AnalogyItem(
            emoji: "📞",
            tag: "TCP HANDSHAKE",
            hook: "The awkward video call check-in...",
            explanation: "SYN: 'Can you hear me?' SYN-ACK: 'Yes, can you hear me?' ACK: 'Yes, loud and clear!' That's the entire 3-way handshake before real data starts flowing."
        ),
        // 14. Elevator Disk Scheduling
        AnalogyItem(
            emoji: "🛗",
            tag: "DISK SCHEDULING",
            hook: "Why elevators don't zigzag floors...",
            explanation: "Elevators don't go from floor 2 to 40 then back to 3. They sweep steadily all the way up and all the way down. Hard drives use the exact same SCAN algorithm."
        ),
        // 15. Concurrency Semaphores
        AnalogyItem(
            emoji: "🔑",
            tag: "SEMAPHORES",
            hook: "The cafe with 3 bathroom keys on the hook...",
            explanation: "A semaphore is just a hook with 3 keys. As long as keys are hanging, people enter. When all 3 are in use, the next person must wait for one to return."
        ),
        // 16. Breadth-First Search
        AnalogyItem(
            emoji: "🌊",
            tag: "BREADTH-FIRST SEARCH",
            hook: "Dropping a pebble into a calm puddle...",
            explanation: "BFS ripples outward in concentric rings. It visits everyone 1 hop away before touching anyone 2 hops away, guaranteeing the shortest path."
        ),
        // 17. Depth-First Search
        AnalogyItem(
            emoji: "🌿",
            tag: "DEPTH-FIRST SEARCH",
            hook: "Exploring every dead-end in a hedge maze...",
            explanation: "DFS picks one path and sprints down it until hitting a brick wall, then carefully backtracks step-by-step to the last fork in the path."
        ),
        // 18. Stripe Idempotency
        AnalogyItem(
            emoji: "💳",
            tag: "STRIPE IDEMPOTENCY",
            hook: "Tapping 'Pay' twice on spotty Wi-Fi...",
            explanation: "If you double-tap 'Buy', Stripe attaches a unique token so your card is only charged once, no matter how many times the request retries."
        ),
        // 19. Netflix Chaos Monkey
        AnalogyItem(
            emoji: "🐒",
            tag: "CHAOS ENGINEERING",
            hook: "Unplugging random server cables on purpose...",
            explanation: "Netflix built 'Chaos Monkey' to randomly shut down production servers during work hours, ensuring their architecture survives real crashes before users notice."
        ),
        // 20. Uber Hexagonal H3
        AnalogyItem(
            emoji: "🚕",
            tag: "UBER GEO-SHARDING",
            hook: "Why ride-share apps love hexagons...",
            explanation: "Uber divides the world into hexagons (H3). Unlike squares, every neighboring hexagon is the exact same distance from the center, making dispatch math clean."
        ),
        // 21. Vector Embeddings
        AnalogyItem(
            emoji: "🗺️",
            tag: "VECTOR EMBEDDINGS",
            hook: "Giving every word a GPS coordinate...",
            explanation: "AI models turn words into coordinates in 1,500-dimensional space. 'King' minus 'Man' plus 'Woman' lands right next to the coordinate for 'Queen'."
        ),
        // 22. GPU vs CPU
        AnalogyItem(
            emoji: "🎨",
            tag: "GPU PARALLELISM",
            hook: "1 rocket scientist vs 1,000 kids with crayons...",
            explanation: "A CPU is a genius mathematician who solves one complex equation at a time. A GPU is 1,000 kids who can all color a million screen pixels at the exact same millisecond."
        ),
        // 23. Virtual Memory & Page Faults
        AnalogyItem(
            emoji: "🧥",
            tag: "VIRTUAL MEMORY",
            hook: "Keeping winter coats in the attic...",
            explanation: "Your bedroom closet (RAM) only holds clothes for today. When winter hits, the OS brings coats down from the attic (SSD) — that tiny pause is a page fault."
        ),
        // 24. B-Trees
        AnalogyItem(
            emoji: "🛫",
            tag: "B-TREES",
            hook: "Airport departure flight boards...",
            explanation: "Instead of searching all 1,000 flights one by one, departure boards group flights by time and terminal so you can find your gate in just 2 or 3 glances."
        ),
        // 25. Deadlocks
        AnalogyItem(
            emoji: "🚪",
            tag: "DEADLOCKS",
            hook: "Two polite people at a single doorway...",
            explanation: "'After you!' 'No, after you!' When Thread A holds Resource 1 waiting for 2, and Thread B holds Resource 2 waiting for 1, neither can move forward forever."
        ),
        // 26. Rate Limiting (Token Bucket)
        AnalogyItem(
            emoji: "🎟️",
            tag: "TOKEN BUCKET",
            hook: "The arcade token dispenser...",
            explanation: "A dispenser drops 1 token into the jar every second. If you have 5 tokens, you can play 5 fast games, but once it's empty, you must wait for the next drop."
        ),
        // 27. Citadel / Nanosecond Arbitrage
        AnalogyItem(
            emoji: "⚡️",
            tag: "MARKET LATENCY",
            hook: "Speed of light in fiber optic glass...",
            explanation: "Light travels 20 centimeters in 1 nanosecond. In quant trading, servers are placed right inside the exchange room so the physical wire is physically shorter."
        ),
        // 28. MapReduce
        AnalogyItem(
            emoji: "🪙",
            tag: "MAPREDUCE",
            hook: "Counting piggy bank coins with 4 friends...",
            explanation: "Give a fistful of coins to 4 friends to count their own piles (Map), then sum their 4 subtotals together on a whiteboard (Reduce)."
        ),
        // 29. Tail Call Optimization
        AnalogyItem(
            emoji: "🏃",
            tag: "TAIL CALLS",
            hook: "Passing a baton instead of waiting at the finish...",
            explanation: "If the very last thing a function does is call another function, the computer reuses the same workspace desk instead of stacking a new pile of papers on top."
        ),
        // 30. Apple Unified Memory
        AnalogyItem(
            emoji: "🍿",
            tag: "UNIFIED MEMORY",
            hook: "Sharing one big bowl of popcorn...",
            explanation: "Old computers copy graphics from CPU RAM to GPU VRAM. Modern unified chips let the CPU and GPU eat from the exact same memory bowl with zero copy time."
        ),
        // 31. Heaps
        AnalogyItem(
            emoji: "🏥",
            tag: "HEAPS",
            hook: "Why the ER doesn't see patients in arrival order...",
            explanation: "Triage keeps the most urgent patient on top. A heap does the same: peek the top in O(1), and adding or removing someone only reshuffles one path, O(log n), never the whole waiting room."
        ),
        // 32. Tries
        AnalogyItem(
            emoji: "⌨️",
            tag: "TRIES",
            hook: "How your keyboard guesses the word after 3 letters...",
            explanation: "Every word sharing a prefix shares a branch. Typing \"cat\" walks 3 steps down one path, and everything below it (cats, catch, catalog) is the autocomplete list. Lookup cost depends on word length, not dictionary size."
        ),
        // 33. Union Find
        AnalogyItem(
            emoji: "👥",
            tag: "UNION FIND",
            hook: "Are you two in the same friend group...",
            explanation: "Every group picks one leader. To check if two people are connected, ask each for their leader. To merge groups, one leader reports to the other. With path compression, asking is almost O(1)."
        ),
        // 34. Intervals
        AnalogyItem(
            emoji: "📅",
            tag: "INTERVALS",
            hook: "Merging overlapping meetings on your calendar...",
            explanation: "Sort meetings by start time, then walk once: if the next starts before the current ends, stretch the current one. Sorting is what makes a single pass enough."
        ),
        // 35. Bit Manipulation
        AnalogyItem(
            emoji: "💡",
            tag: "BIT MASKS",
            hook: "A row of light switches as one number...",
            explanation: "8 switches fit in one byte. Flipping, checking, or clearing a switch is a single AND/OR/XOR on the whole number, so a set of up to 64 flags costs one integer."
        ),
        // 36. Greedy
        AnalogyItem(
            emoji: "🪙",
            tag: "GREEDY",
            hook: "Making change with the biggest coin first...",
            explanation: "With US coins, always taking the largest coin that fits is optimal. Greedy works when the best local choice can never block a better global one. Change the coins to 1, 3, 4 and making 6 breaks it (4+1+1 vs 3+3)."
        ),
        // 37. Linked Lists
        AnalogyItem(
            emoji: "🚂",
            tag: "LINKED LISTS",
            hook: "Adding a train car in the middle of the train...",
            explanation: "Unhook one coupling, hook in the new car, done: O(1) once you're there. But finding car #40 means walking from the engine, O(n). Arrays are the opposite trade."
        ),
        // 38. Backtracking
        AnalogyItem(
            emoji: "🌽",
            tag: "BACKTRACKING",
            hook: "Escaping a corn maze with one hand on the wall...",
            explanation: "Take a path, and the moment it dead-ends, step back to the last fork and try the next one. Backtracking explores choices depth-first and undoes them, pruning paths that can't work early."
        ),
        // 39. Sorting / Merge
        AnalogyItem(
            emoji: "🃏",
            tag: "MERGE SORT",
            hook: "Two friends sorting a deck of cards together...",
            explanation: "Split the deck, each sorts half, then merge by repeatedly taking the smaller top card. Halving log n times and merging n cards per level gives O(n log n)."
        ),
        // 40. Tree Traversal
        AnalogyItem(
            emoji: "🌳",
            tag: "TREE TRAVERSAL",
            hook: "Reading a family tree generation by generation...",
            explanation: "Level-order (BFS) reads grandparents, then parents, then kids, using a queue. Depth-first follows one family line all the way down before backing up, using the call stack."
        ),
        // 41. Monotonic Stack
        AnalogyItem(
            emoji: "🏢",
            tag: "MONOTONIC STACK",
            hook: "Which building blocks your view of the sunset...",
            explanation: "Walk the skyline keeping a stack of taller buildings. Each new building pops every shorter one (they're blocked forever), so every building is pushed and popped once: O(n) total."
        )
    ]
    
    /// Tag keywords that identify which analogies teach a given pattern.
    static func tagKeywords(for pattern: String) -> [String] {
        let p = pattern.lowercased()
        if p.contains("hash") { return ["HASH", "BLOOM"] }
        if p.contains("two pointer") { return ["TWO POINTERS"] }
        if p.contains("sliding") || p.contains("window") { return ["SLIDING WINDOW"] }
        if p.contains("binary search") { return ["BINARY SEARCH", "B-TREES"] }
        if p.contains("stack") || p.contains("queue") { return ["STACK", "QUEUE"] }
        if p.contains("linked") { return ["LINKED"] }
        if p.contains("trie") { return ["TRIE"] }
        if p.contains("tree") { return ["TREE TRAVERSAL", "BREADTH-FIRST", "DEPTH-FIRST"] }
        if p.contains("union") { return ["UNION FIND"] }
        if p.contains("topolog") { return ["TOPOLOGICAL"] }
        if p.contains("graph") || p.contains("bfs") || p.contains("dfs") { return ["BREADTH-FIRST", "DEPTH-FIRST", "TOPOLOGICAL"] }
        if p.contains("dynamic") || p == "dp" { return ["DYNAMIC"] }
        if p.contains("greedy") { return ["GREEDY"] }
        if p.contains("sort") { return ["SORT"] }
        if p.contains("heap") || p.contains("priority") { return ["HEAP"] }
        if p.contains("backtrack") { return ["BACKTRACKING"] }
        if p.contains("divide") { return ["MERGE SORT", "MAPREDUCE"] }
        if p.contains("bit") { return ["BIT"] }
        if p.contains("interval") { return ["INTERVALS"] }
        if p.contains("system") { return ["CONSISTENT", "BLOOM", "TOKEN", "CACHE", "MAPREDUCE", "IDEMPOTENCY", "GEO", "CHAOS"] }
        return []
    }
    
    private static let seenIdsKey = "gales_seen_analogy_ids"
    
    private init() {
        let seen = Set(UserDefaults.standard.stringArray(forKey: Self.seenIdsKey) ?? [])
        self.seenIds = seen
        let first = Self.baselineAnalogies.first(where: { !seen.contains($0.id) }) ?? Self.baselineAnalogies[0]
        self.currentItem = first
        self.loadPersistentCache()
        self.deckQueue = buildDeck(excluding: first.id)
        self.displayedPool = [first]
    }
    
    // MARK: - Queue Rotation & Presentation Lifecycle
    
    /// Every analogy we can show: curated baseline + AI-generated ones cached from earlier sessions.
    private var allAnalogies: [AnalogyItem] {
        var seenLocal = Set<String>()
        return (Self.baselineAnalogies + dynamicCacheByContext.values.flatMap { $0 })
            .filter { seenLocal.insert($0.id).inserted }
    }
    
    /// Shuffled deck of analogies the player hasn't seen yet. When everything has been seen,
    /// the seen-history resets (but never puts `excluding` first, so there's no back-to-back repeat).
    private func buildDeck(excluding currentId: String) -> [AnalogyItem] {
        var unseen = allAnalogies.filter { !seenIds.contains($0.id) && $0.id != currentId }
        if unseen.isEmpty {
            seenIds = [currentId]
            persistSeenIds()
            unseen = allAnalogies.filter { $0.id != currentId }
        }
        return unseen.shuffled()
    }
    
    /// Prepares presentation state and kicks off background contextual lore if needed.
    func preparePresentation(zone: ZoneType? = nil, surge: CompanySurge? = nil) {
        if let zone = zone, let surge = surge {
            preloadContextualAnalogiesIfNeeded(zone: zone, surge: surge)
        }
    }
    
    /// Called when a loading screen appears: make sure it opens on an analogy the player hasn't seen.
    func prepareForDisplay() {
        if let pattern = focusPattern, let match = analogy(forPattern: pattern, preferUnseen: true), !seenIds.contains(match.id) {
            show(match)
            return
        }
        if seenIds.contains(currentItem.id) {
            advance()
        }
    }
    
    /// Pattern the player just worked on (set by the engine when a load starts). Loading screens
    /// prefer an analogy for it, so the wait reinforces what they just saw.
    @Published var focusPattern: String? = nil
    
    /// Best analogy for a pattern, preferring ones the player hasn't seen.
    func analogy(forPattern pattern: String, preferUnseen: Bool = true) -> AnalogyItem? {
        let keys = Self.tagKeywords(for: pattern)
        guard !keys.isEmpty else { return nil }
        let matches = allAnalogies.filter { item in keys.contains { item.tag.uppercased().contains($0) } }
        if preferUnseen, let fresh = matches.filter({ !seenIds.contains($0.id) }).randomElement() { return fresh }
        return matches.randomElement()
    }
    
    /// Whether the current analogy is about the focus pattern (for the "about <pattern>" label).
    var currentMatchesFocus: Bool {
        guard let pattern = focusPattern else { return false }
        return Self.tagKeywords(for: pattern).contains { currentItem.tag.uppercased().contains($0) }
    }
    
    private func show(_ item: AnalogyItem) {
        deckQueue.removeAll { $0.id == item.id }
        currentItem = item
        if !displayedPool.contains(where: { $0.id == item.id }) {
            displayedPool.append(item)
            if displayedPool.count > 8 { displayedPool.removeFirst() }
        }
    }
    
    /// Called once a loading screen has actually been on screen long enough to read.
    func markCurrentSeen() {
        markSeen(currentItem)
    }
    
    /// Player swiped past the analogy while the question was still loading.
    @discardableResult
    func rotateNextAnalogy() -> AnalogyItem {
        markSeen(currentItem)
        return advance()
    }
    
    @discardableResult
    private func advance() -> AnalogyItem {
        if deckQueue.isEmpty {
            deckQueue = buildDeck(excluding: currentItem.id)
        }
        guard !deckQueue.isEmpty else { return currentItem }
        
        let next = deckQueue.removeFirst()
        self.currentItem = next
        
        if !displayedPool.contains(where: { $0.id == next.id }) {
            displayedPool.append(next)
            if displayedPool.count > 8 {
                displayedPool.removeFirst()
            }
        }
        
        return next
    }
    
    private func markSeen(_ item: AnalogyItem) {
        markSeen(id: item.id)
    }
    
    func markSeen(id: String) {
        guard seenIds.insert(id).inserted else { return }
        persistSeenIds()
    }
    
    private func persistSeenIds() {
        UserDefaults.standard.set(Array(seenIds), forKey: Self.seenIdsKey)
    }
    
    // MARK: - Dirt-Cheap Background Gemma / Gemini Generator
    
    func preloadContextualAnalogiesIfNeeded(zone: ZoneType, surge: CompanySurge) {
        guard !isGeneratingAI else { return }
        
        let cleanKey = GeminiKeyStore.apiKey
        guard !cleanKey.isEmpty else { return }
        
        let contextKey = makeContextKey(zone: zone, surge: surge)
        // If we already generated for this context in this session, skip
        if let cached = dynamicCacheByContext[contextKey], cached.count >= 2 {
            return
        }
        
        isGeneratingAI = true
        
        let promptText = """
        Generate 2 CS analogies using quirky daily life comparisons.
        
        Context: \(zone.title) zone (\(zone.domainFlavor))\(surge != .none ? ", \(surge.title) surge" : "").
        
        Requirements:
        1. "emoji": Exactly 1 fitting emoji.
        2. "tag": 2-4 uppercase words for the CS concept (e.g. "CACHE LOCALITY", "STRIPE IDEMPOTENCY", "SLIDING WINDOW", "GPU CORES"). Do NOT make it a sentence or book title.
        3. "hook": A punchy daily life curiosity hook ending with ellipses "..." (e.g. "Why your pantry has a front row...", "Double-tapping the buy button...").
        4. "explanation": 1-2 crisp, witty sentences explaining how the daily life item maps to the CS concept.
        
        Respond with ONLY a valid JSON array matching this schema:
        [
          {
            "emoji": "🥨",
            "tag": "STRING",
            "hook": "STRING...",
            "explanation": "STRING"
          }
        ]
        """
        
        callCheapModelFallback(apiKey: cleanKey, prompt: promptText) { [weak self] result in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isGeneratingAI = false
                switch result {
                case .success(let jsonString):
                    if let newItems = self.parseAnalogyItems(from: jsonString, zone: zone, surge: surge), !newItems.isEmpty {
                        var existing = self.dynamicCacheByContext[contextKey] ?? []
                        existing.append(contentsOf: newItems)
                        self.dynamicCacheByContext[contextKey] = existing
                        
                        // Queue fresh, unseen items for upcoming loading screens
                        for item in newItems where !self.seenIds.contains(item.id) && !self.deckQueue.contains(item) {
                            self.deckQueue.insert(item, at: 0)
                        }
                        
                        self.savePersistentCache()
                    }
                case .failure(let error):
                    print("Contextual analogy generation skipped/failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Lightweight Gemini / Gemma Network Caller
    
    private func callCheapModelFallback(
        apiKey: String,
        prompt: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        GeminiClient.generate(
            apiKey: apiKey,
            prompt: prompt,
            models: cheapModelPriority,
            temperature: 0.85,
            maxOutputTokens: 450,
            completion: completion
        )
    }
    
    // MARK: - JSON Parsing & Sanitation
    
    private func parseAnalogyItems(from text: String, zone: ZoneType, surge: CompanySurge) -> [AnalogyItem]? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let data = cleaned.data(using: .utf8) else { return nil }
        
        struct RawItem: Codable {
            let emoji: String?
            let tag: String?
            let hook: String?
            let explanation: String?
        }
        
        if let rawArray = try? JSONDecoder().decode([RawItem].self, from: data) {
            return rawArray.compactMap { raw in
                guard let hook = raw.hook, !hook.isEmpty,
                      let explanation = raw.explanation, !explanation.isEmpty else {
                    return nil
                }
                
                let emoji = raw.emoji?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? raw.emoji! : "💡"
                let tag = raw.tag?.uppercased().trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? raw.tag!.uppercased() : "TECH INSIGHT"
                
                return AnalogyItem(
                    emoji: emoji,
                    tag: tag,
                    hook: hook,
                    explanation: explanation,
                    zoneName: zone.title,
                    surgeName: surge != .none ? surge.rawValue : nil
                )
            }
        }
        
        return nil
    }
    
    // MARK: - Persistent Storage
    
    private func makeContextKey(zone: ZoneType?, surge: CompanySurge?) -> String {
        let z = zone?.title ?? "General"
        let s = (surge.map { $0 != CompanySurge.none } ?? false) ? surge!.rawValue : "None"
        return "\(z)_\(s)"
    }
    
    private func savePersistentCache() {
        if let data = try? JSONEncoder().encode(dynamicCacheByContext) {
            UserDefaults.standard.set(data, forKey: "gales_cached_dynamic_analogies")
        }
    }
    
    private func loadPersistentCache() {
        if let data = UserDefaults.standard.data(forKey: "gales_cached_dynamic_analogies"),
           let cached = try? JSONDecoder().decode([String: [AnalogyItem]].self, from: data) {
            self.dynamicCacheByContext = cached
        }
    }
}
