import Foundation

/// Grounded repository of authentic real-world company interview questions
struct CompanySurgeQuestionBank {
    
    static func getQuestions(for surge: CompanySurge) -> [Challenge] {
        let rawList: [Challenge]
        switch surge {
        case .meta:
            rawList = metaQuestions
        case .google:
            rawList = googleQuestions
        case .citadel:
            rawList = citadelQuestions
        case .netflix:
            rawList = netflixQuestions
        case .openai:
            rawList = openaiQuestions
        case .anthropic:
            rawList = anthropicQuestions
        case .apple:
            rawList = appleQuestions
        case .stripe:
            rawList = stripeQuestions
        case .uber:
            rawList = uberQuestions
        case .databricks:
            rawList = databricksQuestions
        case .snowflake:
            rawList = snowflakeQuestions
        case .cloudflare:
            rawList = cloudflareQuestions
        case .bloomberg:
            rawList = bloombergQuestions
        case .robinhood:
            rawList = robinhoodQuestions
        case .amazon:
            rawList = amazonQuestions
        case .microsoft:
            rawList = microsoftQuestions
        case .none:
            rawList = []
        default:
            rawList = []
        }
        let all = rawList + (extraQuestions[surge] ?? []) + (interviewBank[surge] ?? [])
        let list = (all.isEmpty && surge != .none) ? genericSurgeQuestions(for: surge) : all
        return list.map { $0.sanitizedForAntiLeak() }
    }
    
    static func question(withId id: String) -> Challenge? {
        for surge in CompanySurge.allCases where surge != .none {
            if let match = getQuestions(for: surge).first(where: { $0.id == id }) { return match }
        }
        return nil
    }
    
    /// Whether a company has hand-written interview questions (vs. only the generic fallback).
    static func hasCuratedQuestions(for surge: CompanySurge) -> Bool {
        !getQuestions(for: surge).filter { !$0.id.hasSuffix("_generic_1") }.isEmpty
    }
    
    static func getRandomQuestion(for surge: CompanySurge) -> Challenge? {
        let questions = getQuestions(for: surge)
        guard !questions.isEmpty else { return nil }
        return questions.randomElement()
    }
    
    static func getUnseenQuestion(for surge: CompanySurge, excluding seenIds: Set<String>) -> Challenge? {
        let questions = getQuestions(for: surge)
        let unseen = questions.filter { !seenIds.contains($0.id) }
        guard !unseen.isEmpty else { return nil }
        return unseen.randomElement()
    }

    
    // MARK: - Meta Interview Questions (System Design & Algorithms)
    static let metaQuestions: [Challenge] = [
        Challenge(
            id: "meta_surge_1",
            title: "Meta TAO Cache Invalidation",
            description: "Meta's TAO caches social-graph nodes in front of MySQL. When a celebrity's profile is updated, its cache entry is invalidated and thousands of readers miss at the same moment, all hitting the database. Which strategy prevents this thundering herd?",
            type: "multiple_choice",
            options: [
                "Leases: only one client may refill a missed key; others wait briefly or read stale",
                "Delete the key on write and let the next reader repopulate it",
                "Write-through: update every cached copy before acknowledging the write",
                "Give hot keys a short TTL so stale entries expire quickly"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Meta's TAO and Memcached infrastructures use leases to grant a single client permission to recalculate a cache miss, while other clients wait or receive stale data briefly to avoid thundering herds.",
            code: nil,
            difficulty: "hard",
            pattern: "System Design",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "META_SURGE",
            parts: [
                ChallengePart(
                    id: "meta_surge_1_p2",
                    partNumber: 2,
                    title: "Follow-up: Cross-Region Graph Replication",
                    description: "INTERVIEWER FOLLOW-UP: Leases fixed the herd, but cross-region replication lag means a user in London who just edited their profile sometimes sees the old version. What is the cheapest way to guarantee they always see their own write?",
                    code: "// Meta Social Graph API Client\nfunc getRelationship(userId: String) -> Relationship {\n    // How to route read requests after a write?\n}",
                    options: [
                        "Pin that user's reads to the primary region for a short window after they write",
                        "Synchronously replicate every write to all regions before acknowledging it",
                        "Read from the nearest replica; replication lag is usually under a second",
                        "Lower cache TTLs in remote regions so stale data expires faster"
                    ],
                    correctIndex: 0,
                    correctLineIndex: nil,
                    explanation: "Only the writer needs to see the write immediately, so only the writer's reads are pinned to the primary until replication catches up. Synchronous global replication also works but makes every write pay cross-ocean latency; reading the nearest replica or tuning TTLs still allows stale reads.",
                    type: "multiple_choice"
                )
            ]
        ),
        Challenge(
            id: "meta_tree_lca",
            title: "Meta: Lowest Common Ancestor of a BST",
            description: "Given the Binary Search Tree below, find the Lowest Common Ancestor (LCA) of nodes p = 2 and q = 8. (The LCA is the lowest node in T that has both p and q as descendants).",
            type: "multiple_choice",
            options: [
                "Node 6",
                "Node 2",
                "Node 4",
                "Node 8"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "In a BST, if one node is smaller than the current node (2 < 6) and the other is larger (8 > 6), they split here, so 6 is the LCA. 2 and 8 are each only an ancestor of themselves, and 4 isn't an ancestor of 8 at all. The walk takes O(h) time.",
            code: """
def lowestCommonAncestor(root, p, q):
    curr = root
    while curr:
        if p.val > curr.val and q.val > curr.val:
            curr = curr.right
        elif p.val < curr.val and q.val < curr.val:
            curr = curr.left
        else:
            return curr
""",
            difficulty: "medium",
            pattern: "Tree Traversal",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "META_SURGE",
            parts: nil,
            treeNodes: [6, 2, 8, 0, 4, 7, 9, nil, nil, 3, 5],
            diagramType: "bst",
            diagramData: ["0": "Root (6)", "1": "p = 2", "2": "q = 8"]
        ),
        Challenge(
            id: "meta_surge_2",
            title: "Live Stream Chat Deduplication",
            description: "Meta Live receives 500,000 chat messages per second. Flaky cellular connections make clients retry, so the same message ID can arrive again up to 30 seconds later. How do you drop duplicates in real time with bounded memory?",
            type: "multiple_choice",
            options: [
                "Time-windowed Bloom filters that rotate out every few seconds",
                "A hash set of every message ID seen on the stream",
                "An LRU cache of the 10,000 most recent message IDs",
                "A unique index on message ID in the chat database"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "A few rotating Bloom filters cover the 30s retry window in fixed memory with O(1) checks (a rare false positive drops one chat message, which is acceptable). A full hash set grows forever, 10,000 IDs covers only 20ms at this rate, and a database index can't absorb 500k writes/sec.",
            code: nil,
            difficulty: "hard",
            pattern: "Sliding Window",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "META_SURGE",
            parts: nil
        )
    ]
    
    // MARK: - Google Interview Questions (Distributed Systems & Algorithms)
    static let googleQuestions: [Challenge] = [
        Challenge(
            id: "google_surge_1",
            title: "Google MapReduce Distributed Key Partitioning",
            description: "In a Google MapReduce job processing 10 Terabytes of web search log entries, key distribution is highly skewed (e.g. 'wikipedia' occurs 1,000,000x more than rare keywords). The Reducer processing 'wikipedia' becomes a straggler. How do you re-architect key distribution?",
            type: "multiple_choice",
            options: [
                "Salt hot keys with a random suffix 0..K-1, reduce, then merge the K partial results",
                "Increase the number of reducers",
                "Range-partition keys instead of hash-partitioning them",
                "Speculatively re-run the straggling reducer on another machine"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Every record for one key goes to one reducer no matter how many reducers or which partitioning scheme you use. Salting splits the hot key into K keys spread over K reducers, and a cheap second pass merges them. Speculative re-runs help slow machines, not slow data.",
            code: nil,
            difficulty: "hard",
            pattern: "Divide and Conquer",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "GOOGLE_SURGE",
            parts: [
                ChallengePart(
                    id: "google_surge_1_p2",
                    partNumber: 2,
                    title: "Follow-up: Identifying Hot Keys Automatically",
                    description: "INTERVIEWER FOLLOW-UP: Hardcoding 'wikipedia' as the hot key doesn't scale. How can each mapper find the top hot keys online, in small fixed memory, as billions of keys stream through?",
                    code: "// Heavy Hitters online streaming algorithm\nfunc processStream(keys: Stream<String>) -> Set<String>",
                    options: [
                        "Count-Min Sketch for frequencies plus a min-heap of the top k",
                        "An exact hash map of counts, flushed every minute",
                        "A HyperLogLog sketch per key",
                        "A Bloom filter that flags keys seen more than once"
                    ],
                    correctIndex: 0,
                    correctLineIndex: nil,
                    explanation: "Count-Min Sketch estimates each key's frequency in fixed memory (it only ever over-counts), and a size-k min-heap keeps the current heavy hitters. An exact map grows with the number of distinct keys, HyperLogLog counts distinct items rather than frequency, and a Bloom filter can't count at all.",
                    type: "multiple_choice"
                )
            ]
        ),
        Challenge(
            id: "google_tree_invert",
            title: "Google: Invert Binary Tree",
            description: "Given the root of the binary tree shown below, you need to invert the tree (swap every node's left and right subtrees recursively). What will the level-order traversal of the inverted tree be?",
            type: "multiple_choice",
            options: [
                "[4, 7, 2, 9, 6, 3, 1]",
                "[4, 2, 7, 3, 1, 9, 6]",
                "[4, 7, 2, 6, 9, 1, 3]",
                "[4, 1, 9, 2, 7, 3, 6]"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Inverting swaps children at each level: 2 and 7 swap positions -> [4, 7, 2]. Then 7's children become 9 and 6, and 2's children become 3 and 1, producing [4, 7, 2, 9, 6, 3, 1].",
            code: """
def invertTree(root):
    if not root:
        return None
    root.left, root.right = invertTree(root.right), invertTree(root.left)
    return root
""",
            difficulty: "easy",
            pattern: "Tree Traversal",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "GOOGLE_SURGE",
            parts: nil,
            treeNodes: [4, 2, 7, 1, 3, 6, 9],
            diagramType: "binary_tree"
        )
    ]
    
    // MARK: - Citadel Quant Questions (Low-Latency & C++)
    static let citadelQuestions: [Challenge] = [
        Challenge(
            id: "citadel_surge_1",
            title: "Citadel Order Book Matching Engine",
            description: "You are designing a sub-microsecond limit order book (LOB) matching engine in C++. To achieve zero GC pauses and deterministic L1 cache hits during high market volatility, how should price levels and limit orders be stored?",
            type: "multiple_choice",
            options: [
                "Array of price levels indexed by tick, each holding an intrusive linked list of pooled orders",
                "std::map<Price, std::deque<Order>> keyed by price",
                "Two binary heaps of orders: max-heap for bids, min-heap for asks",
                "std::unordered_map<Price, std::vector<Order>>"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Prices move in fixed ticks within a bounded band, so a flat array gives O(1), cache-friendly access to any level. Orders come from a preallocated pool and are linked intrusively, so cancelling is an O(1) unlink with no allocation. std::map and heaps allocate on insert and cost O(log n); vector erase on cancel is O(n).",
            code: """
// C++ Order Book Structure
struct Order {
    uint64_t id;
    uint32_t qty;
    Order* prev;
    Order* next;
};
""",
            difficulty: "hard",
            pattern: "Linked List",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "CITADEL_SURGE",
            parts: nil
        ),
        Challenge(
            id: "citadel_tree_max_path_sum",
            title: "Citadel: Binary Tree Maximum Path Sum",
            description: "A path in a binary tree is any sequence of nodes where each pair of adjacent nodes has an edge connecting them. For the tree shown below containing negative asset returns, find the maximum path sum.",
            type: "multiple_choice",
            options: [
                "42",
                "34",
                "35",
                "41"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "The best path is 15 → 20 → 7 = 42. Going through the root (9 → −10 → 20 → 15) gives only 34 because −10 + 9 < 0, 20 → 15 alone is 35, and 41 is the sum of all nodes, which isn't a single path.",
            code: """
def maxPathSum(root):
    max_sum = float('-inf')
    def gain(node):
        nonlocal max_sum
        if not node: return 0
        left = max(gain(node.left), 0)
        right = max(gain(node.right), 0)
        max_sum = max(max_sum, node.val + left + right)
        return node.val + max(left, right)
    gain(root)
    return max_sum
""",
            difficulty: "hard",
            pattern: "Dynamic Programming",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "CITADEL_SURGE",
            parts: nil,
            treeNodes: [-10, 9, 20, nil, nil, 15, 7],
            diagramType: "binary_tree"
        )
    ]
    
    // MARK: - OpenAI Questions (LLM Architecture, Attention & GPU Kernels)
    static let openaiQuestions: [Challenge] = [
        Challenge(
            id: "openai_surge_1",
            title: "FlashAttention GPU SRAM Tiling",
            description: "Standard self-attention computes $S = QK^T$ and $P = \\text{softmax}(S)$ before multiplying by $V$. At context length $N=32768$, writing the $N \\times N$ matrices to GPU HBM and reading them back makes attention memory-bandwidth bound. How does FlashAttention cut HBM traffic while still computing exact attention?",
            type: "multiple_choice",
            options: [
                "Tile Q, K, V into on-chip SRAM and use an online softmax, never writing the full N × N matrix to HBM",
                "Let each token attend only to a local window of nearby tokens",
                "Approximate K and V with low-rank projections along the sequence axis",
                "Store S and P in FP8 to halve the bytes moved"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "FlashAttention fuses the whole computation into one kernel: blocks of Q, K and V are loaded into SRAM, and a running max/sum lets softmax be computed block by block, so S and P never touch HBM. The result is exact. Local windows and low-rank projections are approximations that change the model, and FP8 only shrinks a constant factor.",
            code: nil,
            difficulty: "hard",
            pattern: "Divide and Conquer",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "OPENAI_SURGE",
            parts: [
                ChallengePart(
                    id: "openai_surge_1_p2",
                    partNumber: 2,
                    title: "Follow-up: PagedAttention for KV Cache",
                    description: "INTERVIEWER FOLLOW-UP: Standard contiguous memory allocation for KV cache wastes up to 60-80% of VRAM due to internal fragmentation and over-allocation. What OS-inspired technique solves this?",
                    code: "// vLLM / PagedAttention Architecture\nclass PagedKVCacheManager {\n    // Allocates fixed-size blocks (e.g. 16 tokens/block)\n}",
                    options: [
                        "Split the KV cache into fixed-size blocks mapped through a per-request block table",
                        "Preallocate each request's KV cache at the maximum context length",
                        "Copy the KV cache into a larger contiguous buffer whenever it fills up",
                        "Quantize the KV cache to 4-bit"
                    ],
                    correctIndex: 0,
                    correctLineIndex: nil,
                    explanation: "PagedAttention (vLLM) treats KV memory like OS virtual memory: small fixed-size blocks are allocated on demand and found through a block table, so waste is limited to the last partial block and blocks can be shared between requests. Max-length preallocation is the source of the waste, regrowing copies are expensive, and quantization shrinks memory without fixing fragmentation.",
                    type: "multiple_choice"
                )
            ]
        )
    ]
    
    // MARK: - Anthropic Questions (Alignment, Context Windows & Reliability)
    static let anthropicQuestions: [Challenge] = [
        Challenge(
            id: "anthropic_surge_1",
            title: "Claude Prompt Caching & Prefix Trees",
            description: "Anthropic Claude supports Prompt Caching for large system prompts and context documents. When 10,000 users send requests sharing a common 50,000 token system prompt, how does the inference engine avoid re-computing attention for the prefix?",
            type: "multiple_choice",
            options: [
                "Keep the prefix's KV cache in a radix tree keyed by token sequence and reuse it on a match",
                "Cache the final response text keyed by a hash of the full prompt",
                "Precompute one embedding vector for the system prompt and prepend it",
                "Batch the 10,000 requests together so the prefix runs once per batch"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "The expensive part is the prefix's attention keys and values. Storing them in a radix tree keyed by tokens lets any request sharing the prefix skip straight to its own new tokens. Response caching only helps identical prompts, a single embedding loses the per-token state attention needs, and batching still computes the prefix for every sequence.",
            code: nil,
            difficulty: "hard",
            pattern: "Trie",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "ANTHROPIC_SURGE",
            parts: nil
        )
    ]
    
    // MARK: - Apple Questions (Embedded C/C++, Memory & Low-Level)
    static let appleQuestions: [Challenge] = [
        Challenge(
            id: "apple_surge_1",
            title: "Apple Embedded Hardware ISR Buffer Safety",
            description: "On Apple Silicon hardware controllers, an Interrupt Service Routine (ISR) handles incoming sensor packets over SPI. Why is calling dynamic heap memory allocation (e.g. malloc or new) inside an ISR forbidden?",
            type: "multiple_choice",
            options: [
                "malloc may take a lock the interrupted code already holds, and its run time is unbounded",
                "Interrupt context has a tiny stack that malloc's bookkeeping would overflow",
                "Memory allocated in an ISR is freed automatically when the ISR returns",
                "The heap lives in virtual memory, which is unmapped while interrupts are masked"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "If the interrupt fires while the main code is inside malloc holding the allocator lock, the ISR blocks on that lock forever and deadlocks. Allocators also search free lists with no time bound, which breaks interrupt latency guarantees. ISRs should copy data into a preallocated ring buffer and defer the real work.",
            code: """
// Hardware Interrupt Routine
void __attribute__((interrupt)) handle_sensor_spi_isr() {
    // What is safe to do here?
}
""",
            difficulty: "hard",
            pattern: "System Design",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "APPLE_SURGE",
            parts: nil
        ),
        Challenge(
            id: "apple_tree_max_depth",
            title: "Apple: Maximum Depth of Binary Tree",
            description: "Given the binary tree below representing an iOS view hierarchy, what is its maximum depth (the number of nodes along the longest path from root to leaf)?",
            type: "multiple_choice",
            options: [
                "3",
                "2",
                "4",
                "5"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "The longest root-to-leaf path is 3 → 20 → 15 (or 7), which has 3 nodes. 2 is what you get if you count edges instead of nodes, and 5 is the total node count. The recurrence is max(depth(left), depth(right)) + 1.",
            code: """
def maxDepth(root):
    if not root:
        return 0
    return max(maxDepth(root.left), maxDepth(root.right)) + 1
""",
            difficulty: "easy",
            pattern: "Tree Traversal",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "APPLE_SURGE",
            parts: nil,
            treeNodes: [3, 9, 20, nil, nil, 15, 7],
            diagramType: "binary_tree"
        )
    ]
    
    // MARK: - Netflix Questions (Streaming, Throughput & Resiliency)
    static let netflixQuestions: [Challenge] = [
        Challenge(
            id: "netflix_surge_1",
            title: "Netflix Video CDN Adaptive Bitrate Switching",
            description: "Netflix Open Connect edge servers stream 4K video streams. When network congestion spikes, client playback buffers drop. Which algorithm adjusts video chunk quality smoothly without causing video stuttering or constant resolution flipping?",
            type: "multiple_choice",
            options: [
                "Buffer-based (BOLA): choose bitrate from how full the playback buffer is",
                "Throughput-based: pick the highest bitrate below the last segment's measured speed",
                "Drop to the lowest bitrate after any stall, then step up one level per segment",
                "Pick the bitrate matching the average throughput of the whole session so far"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Buffer occupancy is a smooth, lagging signal: a full buffer can ride out a dip without switching, and a draining buffer steps quality down early. Last-segment throughput is noisy and causes constant flipping, stall-then-climb reacts only after the user already saw a stall, and the session average reacts far too slowly to congestion.",
            code: nil,
            difficulty: "medium",
            pattern: "Greedy",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "NETFLIX_SURGE",
            parts: nil
        )
    ]
    
    // MARK: - Microsoft Interview Questions
    static let microsoftQuestions: [Challenge] = [
        Challenge(
            id: "msft_tree_validate",
            title: "Microsoft: Validate Binary Search Tree",
            description: "Examine the binary tree in the diagram. Is this a valid Binary Search Tree (where every node's left subtree contains only values strictly less, and right subtree strictly greater)?",
            type: "multiple_choice",
            options: [
                "Invalid: 4 is in 5's right subtree but is smaller than 5",
                "Valid: every node is correctly ordered relative to its own children",
                "Invalid: node 1 is a leaf, so the tree isn't balanced",
                "Valid: 3 < 4 < 6, so the right subtree is a valid BST"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Every node in 5's right subtree must be greater than 5, and 4 (and 3) aren't. Checking only parent-child pairs misses this, which is why the solution passes a (low, high) range down the tree. Balance has nothing to do with BST validity. An in-order traversal gives 1, 5, 3, 4, 6, which isn't sorted.",
            code: """
def isValidBST(root):
    def validate(node, low=float('-inf'), high=float('inf')):
        if not node:
            return True
        if not (low < node.val < high):
            return False
        return validate(node.left, low, node.val) and validate(node.right, node.val, high)
    return validate(root)
""",
            difficulty: "medium",
            pattern: "Tree Traversal",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "MICROSOFT_SURGE",
            parts: nil,
            treeNodes: [5, 1, 4, nil, nil, 3, 6],
            diagramType: "binary_tree"
        )
    ]
    
    // MARK: - Amazon Interview Questions
    static let amazonQuestions: [Challenge] = [
        Challenge(
            id: "amzn_tree_right_view",
            title: "Amazon: Binary Tree Right Side View",
            description: "Imagine standing on the right side of the binary tree shown in the diagram. What node values are visible from top to bottom?",
            type: "multiple_choice",
            options: [
                "[1, 3, 4]",
                "[1, 3, 5]",
                "[1, 2, 5]",
                "[1, 3]"
            ],
            correctIndex: 0,
            correctLineIndex: nil,
            explanation: "Take the rightmost node of each BFS level: level 0 → 1, level 1 → 3, level 2 → 4. Node 5 is on the same level as 4 but further left, so it's hidden. Following only right children would miss levels where the rightmost node hangs off a left branch.",
            code: """
def rightSideView(root):
    if not root: return []
    res = []
    queue = [root]
    while queue:
        res.append(queue[-1].val) # rightmost element
        queue = [child for node in queue for child in (node.left, node.right) if child]
    return res
""",
            difficulty: "medium",
            pattern: "Tree Traversal",
            initialCode: nil,
            expectedOutput: nil,
            companySurge: "AMAZON_SURGE",
            parts: nil,
            treeNodes: [1, 2, 3, nil, 5, nil, 4],
            diagramType: "binary_tree"
        )
    ]
    
    // MARK: - Generic Surge Questions Fallback
    static func genericSurgeQuestions(for surge: CompanySurge) -> [Challenge] {
        return [
            Challenge(
                id: "\(surge.rawValue.lowercased())_generic_1",
                title: "Read Spike Protection",
                description: "During a peak traffic event at \(surge.companyName), database read requests spike 10x. How do you protect the primary database from cascading failure while keeping read latency low?",
                type: "multiple_choice",
                options: [
                    "Read-through cache with request coalescing and a circuit breaker",
                    "Add read replicas and route all reads to them synchronously",
                    "Vertically scale the primary database instance",
                    "Rate-limit every client to a fixed requests-per-second quota"
                ],
                correctIndex: 0,
                correctLineIndex: nil,
                explanation: "A cache absorbs repeated reads, request coalescing stops a thundering herd on cache misses, and the circuit breaker sheds load before the primary falls over. Replicas help but lag and still take every miss; vertical scaling and blanket rate limits don't address the spike shape.",
                code: nil,
                difficulty: "medium",
                pattern: "System Design",
                initialCode: nil,
                expectedOutput: nil,
                companySurge: surge.rawValue,
                parts: nil
            )
        ]
    }
    
    // MARK: - Additional interview questions
    // Options are written correct-first; they're shuffled when the card is served.
    
    private static func interviewMCQ(_ id: String, _ surge: CompanySurge, _ title: String, _ description: String,
                                     options: [String], explanation: String, pattern: String,
                                     difficulty: String = "hard", code: String? = nil) -> Challenge {
        Challenge(id: id, title: title, description: description, type: "multiple_choice",
                  options: options, correctIndex: 0, explanation: explanation, code: code,
                  difficulty: difficulty, pattern: pattern, companySurge: surge.rawValue)
    }
    
    /// Multi-part interview rounds loaded from InterviewBank.json (based on commonly reported new-grad questions).
    static let interviewBank: [CompanySurge: [Challenge]] = {
        guard let url = Bundle.main.url(forResource: "InterviewBank", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Challenge].self, from: data) else {
            assertionFailure("InterviewBank.json missing or invalid")
            return [:]
        }
        return Dictionary(grouping: list) { CompanySurge(rawValue: $0.companySurge ?? "") ?? .none }
    }()
    
    static let extraQuestions: [CompanySurge: [Challenge]] = [
        .stripe: [
            interviewMCQ("stripe_idempotency", .stripe, "Retried Charges",
                "A client's request to charge a card times out, so it retries. The first request actually succeeded. How does the payments API guarantee the customer is charged exactly once?",
                options: [
                    "Client sends an idempotency key; the server stores the first response under it and replays it for retries",
                    "Reject any charge with the same amount and card within 60 seconds",
                    "Wrap the charge in a database transaction so the retry rolls back",
                    "Have the client wait longer before retrying"
                ],
                explanation: "The key identifies the logical operation, so a retry returns the stored result instead of charging again, even if the first attempt's response was lost. A 60-second amount/card window blocks legitimate repeat purchases, a transaction can't roll back a charge that already committed, and a longer timeout only makes the race less likely.",
                pattern: "Hash Map", difficulty: "medium"),
        ],
        .janeStreet: [
            interviewMCQ("janestreet_arbitrage", .janeStreet, "Currency Arbitrage",
                "You have exchange rates between n currencies. Decide if some cycle of trades turns 1 unit into more than 1.",
                options: [
                    "Weight each edge −log(rate) and run Bellman-Ford; a negative cycle is an arbitrage",
                    "Run Dijkstra from each currency on −log(rate) weights",
                    "BFS from each currency and multiply rates along the first cycle found",
                    "Sort the rates and check whether the largest three multiply to more than 1"
                ],
                explanation: "A product of rates above 1 is a sum of −log(rate) below 0, so arbitrage is exactly a negative cycle, which Bellman-Ford detects in O(V·E). Dijkstra is incorrect with negative weights, BFS checks one cycle per start rather than all of them, and the three largest rates may not form a cycle.",
                pattern: "Graph BFS / DFS"),
            interviewMCQ("janestreet_reservoir", .janeStreet, "Sample a Stream",
                "Trades stream past once and you don't know how many there will be. Keep one trade chosen uniformly at random, using O(1) memory.",
                options: [
                    "Reservoir sampling: replace the kept trade with the i-th trade with probability 1/i",
                    "Keep each trade with probability 1/2, replacing the kept one",
                    "Keep the first trade, then switch to a random one at the end",
                    "Hash each trade and keep the one with the smallest hash"
                ],
                explanation: "With probability 1/i, trade i is chosen, and it then survives every later trade j with probability (1 − 1/j), which telescopes to exactly 1/n for every trade. A fixed 1/2 heavily favors recent trades, \"a random one at the end\" needs memory of all trades, and the smallest hash is only uniform for an ideal random hash, not a guarantee.",
                pattern: "Math & Geometry")
        ],
        .uber: [
            interviewMCQ("uber_nearest_drivers", .uber, "Nearest Drivers",
                "A rider requests a car. From 2 million moving drivers, find the ~10 nearest within milliseconds, while driver locations update every few seconds.",
                options: [
                    "Bucket drivers into geospatial cells (geohash / H3) and search the rider's cell and its neighbors",
                    "Compute the distance to every driver and sort",
                    "Keep one global min-heap of drivers ordered by distance to the rider",
                    "Store drivers in a B-tree keyed by latitude only"
                ],
                explanation: "Cells turn a nearest-neighbor search into checking a few small buckets, and a location update is just moving a driver between cells. Scanning everyone is 2 million distance computations per request, a heap ordered by distance has to be rebuilt for every rider, and latitude alone ignores longitude, so \"close in latitude\" can be far away.",
                pattern: "System Design", difficulty: "medium")
        ],
        .anthropic: [
            interviewMCQ("anthropic_near_dupes", .anthropic, "Near-Duplicate Documents",
                "A training corpus has 5 billion web documents. Find pairs that are near-duplicates (e.g. Jaccard similarity of word shingles above 0.8) without comparing all pairs.",
                options: [
                    "MinHash signatures with locality-sensitive hashing to bucket likely matches",
                    "Hash each full document and group identical hashes",
                    "Compare every pair's shingle sets in a distributed job",
                    "Sort documents by length and compare neighbors"
                ],
                explanation: "MinHash compresses each document into a short signature whose agreement estimates Jaccard similarity, and LSH bands put similar signatures in the same buckets, so only candidates are compared. Exact hashes only catch identical copies, all pairs is ~10¹⁹ comparisons, and equal length says nothing about content.",
                pattern: "Hash Map")
        ],
        .amazon: [
            interviewMCQ("amzn_robot_grid", .amazon, "Warehouse Robot Routing",
                "A warehouse floor is a grid with shelves as obstacles. A robot moves up/down/left/right, one cell per step. Find the fewest steps to a pick location.",
                options: [
                    "BFS from the robot's cell, marking cells visited as they're enqueued",
                    "DFS from the robot's cell, keeping the shortest path found",
                    "Dijkstra's algorithm with a priority queue",
                    "Greedily step toward the target, backing up when blocked"
                ],
                explanation: "Every move costs the same, so BFS reaches each cell first by a shortest path, in O(rows × cols). DFS must explore every path to be sure, Dijkstra gives the same answer with extra log-factor overhead for equal weights, and greedy stepping can walk into dead ends and miss shorter routes.",
                pattern: "Graph BFS / DFS", difficulty: "medium")
        ],
        .microsoft: [
            interviewMCQ("msft_deadlock", .microsoft, "Deadlock Detection",
                "Each thread waits on at most one lock, and each lock is held by one thread. Given the wait-for relationships, detect whether the system is deadlocked.",
                options: [
                    "Build a wait-for graph and look for a cycle with DFS (white/gray/black coloring)",
                    "Check whether any lock has more than one waiting thread",
                    "Run BFS from each thread and check that it reaches every other thread",
                    "Sort threads by ID and check for out-of-order lock acquisition"
                ],
                explanation: "A deadlock is exactly a cycle of threads each waiting on the next, and DFS finds a cycle when it reaches a gray (in-progress) node, in O(V + E). Several waiters on one lock is normal contention, reachability isn't a cycle, and lock ordering is a prevention rule, not a detection method.",
                pattern: "Graph BFS / DFS")
        ]
    ]
    
    // Additional fallbacks for other companies
    static let stripeQuestions: [Challenge] = []
    static let uberQuestions: [Challenge] = []
    static let databricksQuestions: [Challenge] = []
    static let snowflakeQuestions: [Challenge] = []
    static let cloudflareQuestions: [Challenge] = []
    static let bloombergQuestions: [Challenge] = []
    static let robinhoodQuestions: [Challenge] = []
}
