import Foundation

/// Curated Offline Masterclass Lesson Bank with Hand-Crafted Interactive Step-by-Step Visualizations
struct CuratedLessonBank {
    
    /// Curated lesson for a pattern, or nil if there isn't one (better no lesson than the wrong one).
    static func getLesson(for patternName: String) -> Challenge? {
        let clean = patternName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.contains("sliding") || clean.contains("window") { return slidingWindowLesson }
        if clean.contains("two pointer") { return twoPointersLesson }
        if clean.contains("binary search") { return binarySearchLesson }
        if clean.contains("stack") || clean.contains("monotonic") { return stackLesson }
        if clean.contains("linked list") { return linkedListLesson }
        if clean.contains("tree") && !clean.contains("trie") { return treeTraversalLesson }
        if clean.contains("dynamic") || clean == "dp" { return dynamicProgrammingLesson }
        if clean.contains("graph") || clean.contains("bfs") || clean.contains("dfs") { return graphLesson }
        if clean.contains("hash") { return hashMapLesson }
        if clean.contains("interval") || clean.contains("greedy") { return greedyIntervalLesson }
        return nil
    }
    
    // MARK: - 0. Big-O primer (shown once, as the very first card)
    static let bigOPrimerLesson = Challenge(
        id: "lesson_big_o_primer",
        title: "Big-O in 60 seconds",
        description: "Almost every question asks how an approach **scales**. Big-O describes how the work grows as the input size `n` grows, ignoring small details like constant factors.",
        type: "lesson",
        difficulty: "core",
        pattern: "Big-O",
        lessonPayload: LessonPayload(
            visualizerType: "complexity",
            arrayItems: [1, 4, 16, 64, 256],
            target: 16,
            steps: [
                VisualizerStep(stepIndex: 0, highlightIndices: [0],
                               annotation: "O(1), constant: looking up a key in a hash map takes about the same time whether it holds 16 items or 16 million.",
                               stateSummary: "O(1) → 1 step"),
                VisualizerStep(stepIndex: 1, highlightIndices: [0, 1],
                               annotation: "O(log n): binary search halves the range each step, so 16 items need only about 4 checks.",
                               stateSummary: "O(log n) → 4 steps"),
                VisualizerStep(stepIndex: 2, highlightIndices: [0, 1, 2],
                               annotation: "O(n), linear: looking at every item once. Twice the data, twice the work.",
                               stateSummary: "O(n) → 16 steps"),
                VisualizerStep(stepIndex: 3, highlightIndices: [0, 1, 2, 3],
                               annotation: "O(n log n): what good sorting costs. Slightly more than linear.",
                               stateSummary: "O(n log n) → 64 steps"),
                VisualizerStep(stepIndex: 4, highlightIndices: [0, 1, 2, 3, 4],
                               annotation: "O(n²), quadratic: comparing every pair with two nested loops. At 16 items it's already 256 steps, and it explodes from there.",
                               stateSummary: "O(n²) → 256 steps")
            ],
            coreIntuition: "Ask: if the input doubles, what happens to the work? Same (O(1)), +1 step (O(log n)), doubles (O(n)), or quadruples (O(n²))?",
            recipeSteps: [
                "Find the line that runs the most times.",
                "Count how that grows with `n`: one loop over the input is `n`, a loop inside a loop is `n × n`, halving each time is `log n`.",
                "Drop constants: `3n + 5` is just **O(n)**.",
                "Keep only the biggest term: `n² + n` is **O(n²)**."
            ],
            pitfalls: [
                "O(1) doesn't mean \"one step\"; it means the work doesn't grow with `n`.",
                "Hidden costs count: sorting first adds O(n log n), and `list.pop(0)` in Python is O(n), not O(1)."
            ],
            complexityNote: "Fast → slow: O(1) < O(log n) < O(n) < O(n log n) < O(n²)"
        )
    )
    
    // MARK: - 1. Sliding Window Masterclass
    static let slidingWindowLesson = Challenge(
        id: "lesson_sliding_window_core",
        title: "Masterclass: Sliding Window",
        description: "The **Sliding Window** pattern converts costly nested $O(n^2)$ sub-array inspections into a linear $O(n)$ single-pass sweep by maintaining a dynamic range `[L...R]` across contiguous items.",
        type: "lesson",
        difficulty: "core",
        pattern: "Sliding Window",
        lessonPayload: LessonPayload(
            visualizerType: "sliding_window",
            arrayItems: [2, 3, 1, 2, 4, 3],
            target: 7,
            steps: [
                VisualizerStep(
                    stepIndex: 0,
                    leftIndex: 0,
                    rightIndex: 0,
                    annotation: "Initialize L=0, R=0. Current window [2], sum = 2 (target is 7). Sum is too small, expand window by advancing R.",
                    stateSummary: "Window [0..0], Sum = 2 < 7 -> Expand R"
                ),
                VisualizerStep(
                    stepIndex: 1,
                    leftIndex: 0,
                    rightIndex: 2,
                    annotation: "Advance R to 2. Window is now [2, 3, 1], sum = 6. Still below target 7, keep expanding.",
                    stateSummary: "Window [0..2], Sum = 6 < 7 -> Expand R"
                ),
                VisualizerStep(
                    stepIndex: 2,
                    leftIndex: 0,
                    rightIndex: 3,
                    annotation: "Advance R to 3. Window is now [2, 3, 1, 2], sum = 8 >= 7! Condition met (length = 4). Now shrink L to find minimal length.",
                    stateSummary: "Window [0..3], Sum = 8 >= 7 -> VALID! Shrink L"
                ),
                VisualizerStep(
                    stepIndex: 3,
                    leftIndex: 1,
                    rightIndex: 3,
                    annotation: "Advance L to 1. Window is now [3, 1, 2], sum = 6 < 7. Condition broke, so stop shrinking and expand R again.",
                    stateSummary: "Window [1..3], Sum = 6 < 7 -> Expand R"
                ),
                VisualizerStep(
                    stepIndex: 4,
                    leftIndex: 4,
                    rightIndex: 5,
                    annotation: "After further steps, window reaches [4, 3] at index [4..5] with sum = 7 >= 7 and optimal minimum length = 2!",
                    stateSummary: "Optimal Window [4..5], Length = 2 found!"
                )
            ],
            coreIntuition: "Think of an accordion: expand right until the constraint is satisfied, then shrink left to optimize the window size.",
            recipeSteps: [
                "1. Initialize `left = 0` and an accumulator state (sum, freq map).",
                "2. Iterate `right` across the array, absorbing `nums[right]` into your window state.",
                "3. Use a `while` loop to shrink `left` as long as the window condition is valid (or invalid for fixed window).",
                "4. Update your answer (`minLen` or `maxLen`) inside the appropriate loop branch."
            ],
            pitfalls: [
                "Off-by-one window length: Length is always `right - left + 1` (inclusive indices).",
                "Forgetting to subtract `nums[left]` from accumulator before incrementing `left++`."
            ],
            codeTemplate: """
            def min_sub_array_len(target, nums):
                left = current_sum = 0
                min_len = float('inf')
                for right in range(len(nums)):
                    current_sum += nums[right]
                    while current_sum >= target:
                        min_len = min(min_len, right - left + 1)
                        current_sum -= nums[left]
                        left += 1
                return 0 if min_len == float('inf') else min_len
            """,
            complexityNote: "Time: O(n) amortized (each item visited at most twice). Space: O(1).",
            whenToUse: ["Longest / shortest contiguous subarray or substring", "\"At most k\" or \"sum ≥ target\" over a range", "Brute force keeps re-scanning overlapping ranges"]
        )
    )
    
    // MARK: - 2. Two Pointers Masterclass
    static let twoPointersLesson = Challenge(
        id: "lesson_two_pointers_core",
        title: "Masterclass: Two Pointers",
        description: "The **Two Pointers** pattern leverages sorted order or symmetric boundaries to eliminate unnecessary comparisons, reducing $O(n^2)$ pair searches to $O(n)$.",
        type: "lesson",
        difficulty: "core",
        pattern: "Two Pointers",
        lessonPayload: LessonPayload(
            visualizerType: "two_pointers",
            arrayItems: [1, 2, 4, 6, 8, 11, 15],
            target: 10,
            steps: [
                VisualizerStep(
                    stepIndex: 0,
                    leftIndex: 0,
                    rightIndex: 6,
                    annotation: "Place L at index 0 (val 1) and R at index 6 (val 15). Sum = 1 + 15 = 16 > 10. Sum is too large, so decrement R.",
                    stateSummary: "1 + 15 = 16 > 10 -> Move R left"
                ),
                VisualizerStep(
                    stepIndex: 1,
                    leftIndex: 0,
                    rightIndex: 5,
                    annotation: "R moves to index 5 (val 11). Sum = 1 + 11 = 12 > 10. Still too large, decrement R again.",
                    stateSummary: "1 + 11 = 12 > 10 -> Move R left"
                ),
                VisualizerStep(
                    stepIndex: 2,
                    leftIndex: 0,
                    rightIndex: 4,
                    annotation: "R moves to index 4 (val 8). Sum = 1 + 8 = 9 < 10. Sum is now too small, so advance L to increase sum.",
                    stateSummary: "1 + 8 = 9 < 10 -> Move L right"
                ),
                VisualizerStep(
                    stepIndex: 3,
                    leftIndex: 1,
                    rightIndex: 4,
                    annotation: "L moves to index 1 (val 2). Sum = 2 + 8 = 10 == 10! Target pair found at indices [1, 4] with values (2, 8).",
                    stateSummary: "2 + 8 = 10 == Target! MATCH FOUND"
                )
            ],
            coreIntuition: "Because the array is sorted, moving `L` strictly increases the sum while moving `R` strictly decreases it. Every step eliminates a row or column of the search space.",
            recipeSteps: [
                "1. Ensure input is sorted (or sort in O(n log n)).",
                "2. Place `left = 0` and `right = count - 1`.",
                "3. Compare `sum = nums[left] + nums[right]` with target:",
                "   - `sum == target`: Return indices or solution.",
                "   - `sum < target`: Increment `left++`.",
                "   - `sum > target`: Decrement `right--`."
            ],
            pitfalls: [
                "Applying two pointers directly on unsorted inputs without sorting first.",
                "Using `left <= right` when duplicate elements cannot be paired with themselves (use `left < right`)."
            ],
            codeTemplate: """
            def two_sum(numbers, target):
                left, right = 0, len(numbers) - 1
                while left < right:
                    curr_sum = numbers[left] + numbers[right]
                    if curr_sum == target:
                        return [left, right]
                    elif curr_sum < target:
                        left += 1
                    else:
                        right -= 1
                return []
            """,
            complexityNote: "Time: O(n) (or O(n log n) if sorting needed). Space: O(1).",
            whenToUse: ["Sorted array and you need a pair or triplet", "Palindromes, or comparing from both ends", "Remove or partition elements in place"]
        )
    )
    
    // MARK: - 3. Binary Search Masterclass
    static let binarySearchLesson = Challenge(
        id: "lesson_binary_search_core",
        title: "Masterclass: Binary Search",
        description: "The **Binary Search** pattern halves the search space at every decision step by evaluating a monotonic condition, turning $O(n)$ scans into ultra-fast $O(\\log n)$.",
        type: "lesson",
        difficulty: "core",
        pattern: "Binary Search",
        lessonPayload: LessonPayload(
            visualizerType: "binary_search",
            arrayItems: [2, 5, 8, 12, 16, 23, 38, 56, 72, 91],
            target: 23,
            steps: [
                VisualizerStep(
                    stepIndex: 0,
                    leftIndex: 0,
                    rightIndex: 9,
                    midIndex: 4,
                    annotation: "Search range [0..9]. Mid index = 4 (val 16). Since 16 < 23, target must lie in the upper half. Set Low = Mid + 1 = 5.",
                    stateSummary: "Mid val 16 < Target 23 -> Discard Left Half"
                ),
                VisualizerStep(
                    stepIndex: 1,
                    leftIndex: 5,
                    rightIndex: 9,
                    midIndex: 7,
                    annotation: "Search range [5..9]. Mid index = 7 (val 56). Since 56 > 23, target must lie in the lower half. Set High = Mid - 1 = 6.",
                    stateSummary: "Mid val 56 > Target 23 -> Discard Right Half"
                ),
                VisualizerStep(
                    stepIndex: 2,
                    leftIndex: 5,
                    rightIndex: 6,
                    midIndex: 5,
                    annotation: "Search range [5..6]. Mid index = 5 (val 23). Mid value 23 == Target 23! Target found at index 5.",
                    stateSummary: "Mid val 23 == Target 23 -> TARGET FOUND at index 5!"
                )
            ],
            coreIntuition: "Binary search isn't just for sorted arrays—it works on ANY problem with a monotonic boolean predicate `F, F, F, T, T, T` (Search over Answer Space).",
            recipeSteps: [
                "1. Define search bounds `low` and `high`.",
                "2. Calculate midpoint safely using `mid = low + (high - low) / 2` to prevent 32-bit integer overflow.",
                "3. Evaluate condition and eliminate half the search range (`low = mid + 1` or `high = mid - 1`)."
            ],
            pitfalls: [
                "Integer overflow bug: `(low + high) / 2` can overflow in standard 32-bit integers. Always write `low + (high - low) / 2`.",
                "Infinite loop on 2-element arrays: mismatch between `<` vs `<=` in while loop."
            ],
            codeTemplate: """
            def binary_search(nums, target):
                low, high = 0, len(nums) - 1
                while low <= high:
                    mid = low + (high - low) // 2
                    if nums[mid] == target:
                        return mid
                    elif nums[mid] < target:
                        low = mid + 1
                    else:
                        high = mid - 1
                return -1
            """,
            complexityNote: "Time: O(log n). Space: O(1).",
            whenToUse: ["Sorted data, or a yes/no condition that flips once", "\"Smallest x such that…\" (binary search the answer)", "You need better than O(n)"]
        )
    )
    
    // MARK: - 4. Stack & Monotonic Stack Masterclass
    static let stackLesson = Challenge(
        id: "lesson_stack_core",
        title: "Masterclass: Monotonic Stack",
        description: "A **monotonic stack** keeps elements that are still *waiting* for an answer, in decreasing order. Each new element resolves everything smaller on top, so finding the next greater element for all items takes $O(n)$ total.",
        type: "lesson",
        difficulty: "core",
        pattern: "Stack / Queue",
        lessonPayload: LessonPayload(
            visualizerType: "stack",
            arrayItems: [2, 1, 5, 6, 2, 3],
            steps: [
                VisualizerStep(stepIndex: 0, leftIndex: 0, stackItems: ["2"],
                               annotation: "Push 2. Nothing bigger has shown up yet, so it waits on the stack.",
                               stateSummary: "push 2"),
                VisualizerStep(stepIndex: 1, leftIndex: 1, stackItems: ["2", "1"],
                               annotation: "1 isn't bigger than the top (2), so it waits too. The stack stays decreasing.",
                               stateSummary: "push 1"),
                VisualizerStep(stepIndex: 2, leftIndex: 2, stackItems: ["5"],
                               annotation: "5 beats the top (1): pop it, next greater of 1 is 5. It also beats 2: pop, answer 5. Then push 5.",
                               stateSummary: "pop 1, pop 2 → both answer 5"),
                VisualizerStep(stepIndex: 3, leftIndex: 3, stackItems: ["6"],
                               annotation: "6 beats 5: pop it (answer 6). Push 6.",
                               stateSummary: "pop 5 → answer 6"),
                VisualizerStep(stepIndex: 4, leftIndex: 4, stackItems: ["6", "2"],
                               annotation: "2 is smaller than 6, so it waits.",
                               stateSummary: "push 2"),
                VisualizerStep(stepIndex: 5, leftIndex: 5, stackItems: ["6", "3"],
                               annotation: "3 beats 2: pop it (answer 3). 6 and 3 never meet anything bigger, so their answer is -1. Result: [5, 5, 6, -1, 3, -1].",
                               stateSummary: "pop 2 → answer 3")
            ],
            coreIntuition: "The stack is a waiting room of elements that haven't found their answer yet. A new element answers everyone smaller than it, and every element is pushed and popped at most once.",
            recipeSteps: [
                "Keep a stack of **indices** still waiting for an answer.",
                "For each `i`: while the stack isn't empty and `nums[i] > nums[stack.top]`, pop and record `nums[i]` as that index's answer.",
                "Push `i`.",
                "Anything left on the stack at the end has no answer (-1)."
            ],
            pitfalls: [
                "Storing values instead of indices: with indices you can also compute distances (e.g. *how many days* until a warmer temperature).",
                "Using `if` instead of `while` when popping: one new element can resolve several waiting ones."
            ],
            codeTemplate: """
            def next_greater_elements(nums):
                stack = []  # indices waiting for an answer
                result = [-1] * len(nums)
                for i, num in enumerate(nums):
                    while stack and num > nums[stack[-1]]:
                        result[stack.pop()] = num
                    stack.append(i)
                return result
            """,
            complexityNote: "Time: O(n), each index pushed and popped once. Space: O(n).",
            whenToUse: ["Next greater / smaller element", "Spans: daily temperatures, stock span, histogram", "Matching brackets or undo history"]
        )
    )
    
    // MARK: - 5. Tree Traversal Masterclass
    static let treeTraversalLesson = Challenge(
        id: "lesson_tree_traversal_core",
        title: "Masterclass: Tree Traversal",
        description: "Binary tree algorithms decompose into either **Breadth-First Search (BFS)** for level-by-level shortest paths, or **Depth-First Search (DFS)** for subtree aggregation.",
        type: "lesson",
        difficulty: "core",
        pattern: "Tree Traversal",
        lessonPayload: LessonPayload(
            visualizerType: "tree_traversal",
            arrayItems: [4, 2, 7, 1, 3, 6, 9],
            steps: [
                VisualizerStep(
                    stepIndex: 0,
                    treeActiveNode: 4,
                    treeVisitedNodes: [4],
                    annotation: "Level 1: Root node 4 visited. Enqueue its children (2, 7).",
                    stateSummary: "Queue Level 1: [4]"
                ),
                VisualizerStep(
                    stepIndex: 1,
                    treeActiveNode: 2,
                    treeVisitedNodes: [4, 2],
                    annotation: "Level 2: Dequeue 2, visit node 2. Enqueue its children (1, 3).",
                    stateSummary: "Queue Level 2: [2, 7]"
                ),
                VisualizerStep(
                    stepIndex: 2,
                    treeActiveNode: 7,
                    treeVisitedNodes: [4, 2, 7],
                    annotation: "Level 2: Dequeue 7, visit node 7. Enqueue its children (6, 9).",
                    stateSummary: "Queue Level 2 finished: [4, 2, 7]"
                ),
                VisualizerStep(
                    stepIndex: 3,
                    treeActiveNode: 1,
                    treeVisitedNodes: [4, 2, 7, 1],
                    annotation: "Level 3: Dequeue 1 (leaf node). No children to enqueue.",
                    stateSummary: "Traversing Level 3 leaves..."
                )
            ],
            coreIntuition: "Use BFS with a queue when you need minimum depth, level averages, or shortest paths. Use DFS (recursion) for subtree properties like maximum depth or lowest common ancestor.",
            recipeSteps: [
                "1. Base case: `guard let root = root else { return baseValue }`",
                "2. Recursively solve for `leftSubtree = dfs(root.left)` and `rightSubtree = dfs(root.right)`.",
                "3. Combine results at root: `return 1 + max(leftSubtree, rightSubtree)`."
            ],
            pitfalls: [
                "Forgetting the null/nil base case causes fatal recursion crashes.",
                "In BFS level-order, remember to capture `let levelSize = queue.count` before the inner loop so newly added children don't corrupt the current level's bounds."
            ],
            codeTemplate: """
            def level_order(root):
                if not root:
                    return []
                queue = [root]
                result = []
                while queue:
                    level_size = len(queue)
                    current_level = []
                    for _ in range(level_size):
                        node = queue.pop(0)
                        current_level.append(node.val)
                        if node.left: queue.append(node.left)
                        if node.right: queue.append(node.right)
                    result.append(current_level)
                return result
            """,
            complexityNote: "Time: O(n) (visits every node once). Space: O(w) for BFS where w is maximum width of tree.",
            whenToUse: ["Level-by-level output or minimum depth → BFS", "Depth, path sums, ancestors → DFS recursion", "BST: use the ordering to skip half the tree"],
            treeNodes: [4, 2, 7, 1, 3, 6, 9]
        )
    )
    
    // MARK: - 6. Hash Map Masterclass
    static let hashMapLesson = Challenge(
        id: "lesson_hash_map_core",
        title: "Masterclass: Hash Map Complements",
        description: "A **hash map** remembers what you've already seen with $O(1)$ lookups, so instead of checking every pair ($O(n^2)$) you ask one question per element: *have I already seen the piece I need?*",
        type: "lesson",
        difficulty: "core",
        pattern: "Hash Map",
        lessonPayload: LessonPayload(
            visualizerType: "hash_map",
            arrayItems: [3, 8, 4, 6],
            target: 10,
            steps: [
                VisualizerStep(stepIndex: 0, leftIndex: 0, stackItems: ["3 → 0"],
                               annotation: "3 needs 10 − 3 = 7. Not in the map yet, so remember 3 at index 0.",
                               stateSummary: "need 7: not seen"),
                VisualizerStep(stepIndex: 1, leftIndex: 1, stackItems: ["3 → 0", "8 → 1"],
                               annotation: "8 needs 2. Not seen. Store 8.",
                               stateSummary: "need 2: not seen"),
                VisualizerStep(stepIndex: 2, leftIndex: 2, stackItems: ["3 → 0", "8 → 1", "4 → 2"],
                               annotation: "4 needs 6. Not seen yet. Store 4.",
                               stateSummary: "need 6: not seen"),
                VisualizerStep(stepIndex: 3, leftIndex: 3, highlightIndices: [2, 3], stackItems: ["3 → 0", "8 → 1", "4 → 2"],
                               annotation: "6 needs 4, and 4 is in the map at index 2. Answer [2, 3], found in one pass with one O(1) lookup per element.",
                               stateSummary: "need 4: FOUND at 2")
            ],
            coreIntuition: "At each element ask: what exact value would complete the answer, and have I seen it? The map turns that question into an O(1) lookup.",
            recipeSteps: [
                "Create an empty map `value → index`.",
                "For each `(i, x)`: compute the complement `need = target - x`.",
                "If `need` is in the map, return `[map[need], i]`.",
                "Otherwise store `map[x] = i` and keep going."
            ],
            pitfalls: [
                "Inserting `x` **before** checking the complement lets an element pair with itself (target 6, x = 3).",
                "Duplicates: storing `value → index` keeps only the last index. Decide whether you need the first, last, or a count."
            ],
            codeTemplate: """
            def two_sum(nums, target):
                seen = {}  # value -> index
                for i, x in enumerate(nums):
                    need = target - x
                    if need in seen:
                        return [seen[need], i]
                    seen[x] = i
                return []
            """,
            complexityNote: "Time: O(n). Space: O(n).",
            whenToUse: ["Find a pair or complement (a + b = target)", "Count frequencies or detect duplicates", "Need a fast \"have I seen this?\" check"]
        )
    )
    
    // MARK: - 7. Dynamic Programming Masterclass
    static let dynamicProgrammingLesson = Challenge(
        id: "lesson_dp_core",
        title: "Masterclass: Dynamic Programming",
        description: "**Dynamic programming** solves each subproblem once and reuses it. Climbing stairs taking 1 or 2 steps: the ways to reach step *i* is the ways to reach *i−1* plus the ways to reach *i−2*.",
        type: "lesson",
        difficulty: "core",
        pattern: "Dynamic Programming",
        lessonPayload: LessonPayload(
            visualizerType: "dp_table",
            arrayItems: [0, 0, 0, 0, 0, 0, 0],
            steps: [
                VisualizerStep(stepIndex: 0, leftIndex: 1, dpValues: [1, 1],
                               annotation: "Base cases: 1 way to stand at step 0 and 1 way to reach step 1.",
                               stateSummary: "dp[0] = 1, dp[1] = 1"),
                VisualizerStep(stepIndex: 1, leftIndex: 2, highlightIndices: [0, 1], dpValues: [1, 1, 2],
                               annotation: "Your last move to step 2 was a 1-step (from 1) or a 2-step (from 0): dp[2] = dp[1] + dp[0] = 2.",
                               stateSummary: "dp[2] = dp[1] + dp[0]"),
                VisualizerStep(stepIndex: 2, leftIndex: 3, highlightIndices: [1, 2], dpValues: [1, 1, 2, 3],
                               annotation: "dp[3] = dp[2] + dp[1] = 3. We reuse dp[2] instead of recomputing it.",
                               stateSummary: "dp[3] = 3"),
                VisualizerStep(stepIndex: 3, leftIndex: 4, highlightIndices: [2, 3], dpValues: [1, 1, 2, 3, 5],
                               annotation: "dp[4] = 3 + 2 = 5.",
                               stateSummary: "dp[4] = 5"),
                VisualizerStep(stepIndex: 4, leftIndex: 6, highlightIndices: [4, 5], dpValues: [1, 1, 2, 3, 5, 8, 13],
                               annotation: "dp[6] = 13. Every cell is filled once from cells already done: O(n), versus O(2ⁿ) for plain recursion.",
                               stateSummary: "dp[6] = 13")
            ],
            coreIntuition: "Three questions: what does dp[i] mean (state), how does it come from smaller states (transition), and what are the smallest answers you know for sure (base cases)?",
            recipeSteps: [
                "**State**: say in words what `dp[i]` means (\"ways to reach step i\").",
                "**Transition**: express `dp[i]` using earlier cells (`dp[i-1] + dp[i-2]`).",
                "**Base cases**: fill the cells the transition can't compute (`dp[0]`, `dp[1]`).",
                "Fill in order so every dependency is ready; if you only need the last two cells, keep two variables."
            ],
            pitfalls: [
                "Plain recursion without memoization recomputes the same subproblems exponentially many times.",
                "Off-by-one states: decide whether `dp[i]` covers the first `i` items or items `0...i`, and stick to it."
            ],
            codeTemplate: """
            def climb_stairs(n):
                prev2, prev1 = 1, 1   # dp[0], dp[1]
                for _ in range(2, n + 1):
                    prev2, prev1 = prev1, prev1 + prev2
                return prev1
            """,
            complexityNote: "Time: O(n). Space: O(1) with two rolling variables.",
            whenToUse: ["Count the ways / minimum cost / maximum value", "Each choice depends on earlier choices", "Brute-force recursion repeats the same subproblems"]
        )
    )
    
    // MARK: - 8. Linked List Masterclass
    static let linkedListLesson = Challenge(
        id: "lesson_linked_list_core",
        title: "Masterclass: Reversing a Linked List",
        description: "Linked list problems are about **rewiring `next` pointers** in place. To reverse a list you walk it once with `prev` and `curr`, flipping one arrow at a time with $O(1)$ extra space.",
        type: "lesson",
        difficulty: "core",
        pattern: "Linked List",
        lessonPayload: LessonPayload(
            visualizerType: "linked_list",
            arrayItems: [1, 2, 3, 4],
            steps: [
                VisualizerStep(stepIndex: 0, leftIndex: -1, rightIndex: 0,
                               annotation: "Start: prev = None, curr = 1. Before touching curr.next, save it (next = 2) or you lose the rest of the list.",
                               stateSummary: "prev = None, curr = 1"),
                VisualizerStep(stepIndex: 1, leftIndex: 0, rightIndex: 1,
                               annotation: "Point 1 back at prev (None), then move prev to 1 and curr to 2.",
                               stateSummary: "1 → None"),
                VisualizerStep(stepIndex: 2, leftIndex: 1, rightIndex: 2,
                               annotation: "Point 2 back at 1. Move both pointers forward.",
                               stateSummary: "2 → 1"),
                VisualizerStep(stepIndex: 3, leftIndex: 2, rightIndex: 3,
                               annotation: "Point 3 back at 2.",
                               stateSummary: "3 → 2"),
                VisualizerStep(stepIndex: 4, leftIndex: 3, rightIndex: 4,
                               annotation: "Point 4 back at 3. curr is now None, so stop and return prev: 4 → 3 → 2 → 1.",
                               stateSummary: "return prev (4)")
            ],
            coreIntuition: "Never overwrite a pointer before saving where it went. Save next, flip curr.next, then step prev and curr forward.",
            recipeSteps: [
                "`prev = None`, `curr = head`.",
                "Save `nxt = curr.next`.",
                "Flip: `curr.next = prev`.",
                "Advance: `prev = curr`, `curr = nxt`. When `curr` is None, `prev` is the new head."
            ],
            pitfalls: [
                "Flipping `curr.next` before saving it severs the rest of the list.",
                "Returning `head` instead of `prev`: the old head is now the tail."
            ],
            codeTemplate: """
            def reverse_list(head):
                prev, curr = None, head
                while curr:
                    nxt = curr.next
                    curr.next = prev
                    prev, curr = curr, nxt
                return prev
            """,
            complexityNote: "Time: O(n). Space: O(1).",
            whenToUse: ["Reverse, reorder or merge lists in place", "O(1) extra space is required", "Fast/slow pointers: find the middle or a cycle"]
        )
    )
    
    // MARK: - 9. Graph BFS / DFS Masterclass
    static let graphLesson = Challenge(
        id: "lesson_graph_core",
        title: "Masterclass: Graph BFS",
        description: "Unlike trees, graphs can have **cycles**, so you track what you've seen. **BFS** explores in rings of distance from the start, which makes the first time you reach a node its shortest path (in an unweighted graph).",
        type: "lesson",
        difficulty: "core",
        pattern: "Graph BFS / DFS",
        lessonPayload: LessonPayload(
            visualizerType: "graph",
            arrayItems: [0, 1, 2, 3, 4, 5],
            steps: [
                VisualizerStep(stepIndex: 0, treeActiveNode: 0, treeVisitedNodes: [0], stackItems: ["1", "2"],
                               annotation: "Start at 0. Mark it seen and enqueue its neighbors 1 and 2, marking them seen as they go in.",
                               stateSummary: "distance 0"),
                VisualizerStep(stepIndex: 1, treeActiveNode: 1, treeVisitedNodes: [0, 1], stackItems: ["2", "3"],
                               annotation: "Dequeue 1. Neighbor 0 is already seen; enqueue 3.",
                               stateSummary: "distance 1"),
                VisualizerStep(stepIndex: 2, treeActiveNode: 2, treeVisitedNodes: [0, 1, 2], stackItems: ["3"],
                               annotation: "Dequeue 2. Its neighbors 0 and 3 are already seen, so the cycle 0-1-3-2 can't trap us.",
                               stateSummary: "distance 1"),
                VisualizerStep(stepIndex: 3, treeActiveNode: 3, treeVisitedNodes: [0, 1, 2, 3], stackItems: ["4"],
                               annotation: "Dequeue 3, two hops from 0. Enqueue 4.",
                               stateSummary: "distance 2"),
                VisualizerStep(stepIndex: 4, treeActiveNode: 5, treeVisitedNodes: [0, 1, 2, 3, 4, 5], stackItems: [],
                               annotation: "Then 4, then 5. BFS reached nodes in order of distance: 0 | 1, 2 | 3 | 4 | 5.",
                               stateSummary: "done")
            ],
            coreIntuition: "BFS is a ripple: a queue processes everything 1 hop away before anything 2 hops away. DFS goes deep first and is the tool for cycles, components and topological order.",
            recipeSteps: [
                "Build an adjacency list from the edges.",
                "Put the start in a queue and in `seen`.",
                "Pop a node; for each neighbor not in `seen`, add it to `seen` **and** the queue.",
                "Repeat until the queue is empty. Track distance by processing one level at a time."
            ],
            pitfalls: [
                "Marking nodes seen when you dequeue instead of when you enqueue lets the same node enter the queue many times.",
                "Using BFS for shortest paths with weighted edges: that needs Dijkstra."
            ],
            codeTemplate: """
            from collections import deque

            def bfs(graph, start):
                seen = {start}
                queue = deque([start])
                while queue:
                    node = queue.popleft()
                    for nb in graph[node]:
                        if nb not in seen:
                            seen.add(nb)
                            queue.append(nb)
                return seen
            """,
            complexityNote: "Time: O(V + E). Space: O(V).",
            whenToUse: ["Shortest path in an unweighted graph or grid", "Connected components or flood fill", "Anything that can loop back: track what you've seen"],
            edges: [[0, 1], [0, 2], [1, 3], [2, 3], [3, 4], [4, 5]]
        )
    )
    
    // MARK: - 10. Greedy & Intervals Masterclass
    static let greedyIntervalLesson = Challenge(
        id: "lesson_greedy_core",
        title: "Masterclass: Merging Intervals",
        description: "Interval problems almost always start with **sorting by start time**. Once sorted, each interval only needs comparing with the last merged one, so a single greedy pass is enough.",
        type: "lesson",
        difficulty: "core",
        pattern: "Intervals",
        lessonPayload: LessonPayload(
            visualizerType: "intervals",
            steps: [
                VisualizerStep(stepIndex: 0, highlightIndices: [0], stackItems: ["1–3"],
                               annotation: "Sort by start (already sorted here). Begin with [1, 3].",
                               stateSummary: "current [1, 3]"),
                VisualizerStep(stepIndex: 1, highlightIndices: [1], stackItems: ["1–6"],
                               annotation: "[2, 6] starts at 2 ≤ 3, so it overlaps. Extend the end to max(3, 6) = 6.",
                               stateSummary: "overlap → [1, 6]"),
                VisualizerStep(stepIndex: 2, highlightIndices: [2], stackItems: ["1–6", "8–10"],
                               annotation: "[8, 10] starts after 6. No overlap: keep [1, 6] and start a new interval.",
                               stateSummary: "gap → new [8, 10]"),
                VisualizerStep(stepIndex: 3, highlightIndices: [3], stackItems: ["1–6", "8–12"],
                               annotation: "[9, 12] overlaps [8, 10]. Extend to 12.",
                               stateSummary: "overlap → [8, 12]"),
                VisualizerStep(stepIndex: 4, highlightIndices: [4], stackItems: ["1–6", "8–12", "15–18"],
                               annotation: "[15, 18] stands alone. One pass after sorting gives [1,6], [8,12], [15,18].",
                               stateSummary: "done")
            ],
            coreIntuition: "Sorting lines everything up on one timeline, so the only interval that can overlap the next one is the one you just merged.",
            recipeSteps: [
                "Sort intervals by start.",
                "Start `merged` with the first interval.",
                "For each next interval: if `start <= merged[-1].end`, set `merged[-1].end = max(end, merged[-1].end)`.",
                "Otherwise append it as a new interval."
            ],
            pitfalls: [
                "Forgetting `max` when merging: `[1, 10]` then `[2, 3]` must stay `[1, 10]`, not shrink to 3.",
                "Room-counting and \"fewest arrows\" problems sort by **end** time instead. Check which greedy choice the problem needs."
            ],
            codeTemplate: """
            def merge(intervals):
                intervals.sort(key=lambda x: x[0])
                merged = [intervals[0]]
                for start, end in intervals[1:]:
                    if start <= merged[-1][1]:
                        merged[-1][1] = max(merged[-1][1], end)
                    else:
                        merged.append([start, end])
                return merged
            """,
            complexityNote: "Time: O(n log n) for the sort. Space: O(n).",
            whenToUse: ["Meetings, bookings, time ranges", "Merge, insert or count overlaps", "Minimum rooms or arrows (sort by start or end)"],
            intervals: [[1, 3], [2, 6], [8, 10], [9, 12], [15, 18]]
        )
    )
}
