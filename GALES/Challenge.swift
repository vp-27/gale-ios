import Foundation

/// "What would you say if the interviewer asked…" prompt: not graded, revealed on tap.
struct FollowUpPrompt: Codable, Equatable, Hashable {
    var narrative: String
    var answer: String
    var explanation: String?
    
    enum CodingKeys: String, CodingKey { case narrative, correct_answer, answer, explanation }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        narrative = try c.decode(String.self, forKey: .narrative)
        answer = (try? c.decode(String.self, forKey: .correct_answer)) ?? (try? c.decode(String.self, forKey: .answer)) ?? ""
        explanation = try? c.decodeIfPresent(String.self, forKey: .explanation)
    }
    
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(narrative, forKey: .narrative)
        try c.encode(answer, forKey: .answer)
        try c.encodeIfPresent(explanation, forKey: .explanation)
    }
}

struct ChallengePart: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var partNumber: Int
    var title: String
    var description: String
    var code: String?
    var options: [String]?
    var correctIndex: Int?
    var correctLineIndex: Int?
    var explanation: String?
    var type: String
    
    enum CodingKeys: String, CodingKey {
        case id, partNumber, part_number, title, description, narrative, code, code_snippet, options, correctIndex, correct_index, correctLineIndex, correct_line_index, explanation, pro_tip, type
    }
    
    init(
        id: String,
        partNumber: Int,
        title: String,
        description: String,
        code: String? = nil,
        options: [String]? = nil,
        correctIndex: Int? = nil,
        correctLineIndex: Int? = nil,
        explanation: String? = nil,
        type: String = "multiple_choice"
    ) {
        self.id = id
        self.partNumber = partNumber
        self.title = title
        self.description = description
        self.code = code
        self.options = options
        self.correctIndex = correctIndex
        self.correctLineIndex = correctLineIndex
        self.explanation = explanation
        self.type = type
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? container.decode(String.self, forKey: .id)) ?? UUID().uuidString
        self.partNumber = (try? container.decode(Int.self, forKey: .partNumber))
            ?? (try? container.decode(Int.self, forKey: .part_number))
            ?? 1
        self.title = (try? container.decode(String.self, forKey: .title)) ?? "Follow-Up Analysis"
        self.description = (try? container.decode(String.self, forKey: .description))
            ?? (try? container.decode(String.self, forKey: .narrative))
            ?? ""
        self.code = (try? container.decodeIfPresent(String.self, forKey: .code))
            ?? (try? container.decodeIfPresent(String.self, forKey: .code_snippet))
        self.options = try? container.decodeIfPresent([String].self, forKey: .options)
        self.correctIndex = (try? container.decodeIfPresent(Int.self, forKey: .correctIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .correct_index))
        self.correctLineIndex = (try? container.decodeIfPresent(Int.self, forKey: .correctLineIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .correct_line_index))
        self.explanation = (try? container.decodeIfPresent(String.self, forKey: .explanation))
            ?? (try? container.decodeIfPresent(String.self, forKey: .pro_tip))
        self.type = (try? container.decodeIfPresent(String.self, forKey: .type)) ?? "multiple_choice"
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(partNumber, forKey: .partNumber)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
        try container.encodeIfPresent(code, forKey: .code)
        try container.encodeIfPresent(options, forKey: .options)
        try container.encodeIfPresent(correctIndex, forKey: .correctIndex)
        try container.encodeIfPresent(correctLineIndex, forKey: .correctLineIndex)
        try container.encodeIfPresent(explanation, forKey: .explanation)
        try container.encode(type, forKey: .type)
    }
}

struct Challenge: Identifiable, Codable {
    let id: String
    var title: String
    var description: String
    var type: String // "multiple_choice", "cloze", "short_answer", "predict_output", "complexity", "ordering", "bug_hunt"
    var options: [String]?
    var correctIndex: Int?
    var correctLineIndex: Int?
    var explanation: String?
    var code: String?
    var difficulty: String?
    var pattern: String?
    var initialCode: String?
    var expectedOutput: String?
    var companySurge: String?
    var parts: [ChallengePart]?
    var treeNodes: [Int?]? // Level-order binary tree array representation (e.g. [4, 2, 7, 1, 3, 6, 9] or [1, nil, 2, 3])
    var diagramType: String? // "binary_tree", "graph", "matrix"
    var diagramData: [String: String]?
    var lessonPayload: LessonPayload?
    /// Open-ended interviewer follow-up shown after answering (think, then tap to reveal).
    var followUp: FollowUpPrompt? = nil
    /// Runtime only (not encoded): set when this card is a scheduled review of question `reviewSourceId`.
    var reviewSourceId: String? = nil
    
    enum CodingKeys: String, CodingKey {
        case id, title, description, narrative, question, type, options, correctIndex, correct_index, correctLineIndex, correct_line_index, explanation, pro_tip, code, code_snippet, difficulty, pattern, initialCode, initial_code, expectedOutput, expected_output, correct_answer, answer, companySurge, company_surge, parts, treeNodes, tree_nodes, diagramType, diagram_type, diagramData, diagram_data
        case lessonPayload, lesson_payload
        case followUp
    }
    
    init(
        id: String,
        title: String,
        description: String,
        type: String,
        options: [String]? = nil,
        correctIndex: Int? = nil,
        correctLineIndex: Int? = nil,
        explanation: String? = nil,
        code: String? = nil,
        difficulty: String? = nil,
        pattern: String? = nil,
        initialCode: String? = nil,
        expectedOutput: String? = nil,
        companySurge: String? = nil,
        parts: [ChallengePart]? = nil,
        treeNodes: [Int?]? = nil,
        diagramType: String? = nil,
        diagramData: [String: String]? = nil,
        lessonPayload: LessonPayload? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.type = type
        self.options = options
        self.correctIndex = correctIndex
        self.correctLineIndex = correctLineIndex
        self.explanation = explanation
        self.code = code
        self.difficulty = difficulty
        self.pattern = pattern
        self.initialCode = initialCode
        self.expectedOutput = expectedOutput
        self.companySurge = companySurge
        self.parts = parts
        self.treeNodes = treeNodes
        self.diagramType = diagramType
        self.diagramData = diagramData
        self.lessonPayload = lessonPayload
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // 1. Decode ID (string or number)
        if let strId = try? container.decode(String.self, forKey: .id) {
            self.id = strId
        } else if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = String(intId)
        } else if let doubleId = try? container.decode(Double.self, forKey: .id) {
            self.id = String(Int(doubleId))
        } else {
            self.id = UUID().uuidString
        }
        
        // 2. Decode Pattern first for title fallbacks
        let pat = (try? container.decodeIfPresent(String.self, forKey: .pattern)) ?? "General"
        self.pattern = pat
        
        // 3. Decode Title
        if let rawTitle = try? container.decodeIfPresent(String.self, forKey: .title), !rawTitle.isEmpty {
            var cleaned = rawTitle
            cleaned = cleaned.replacingOccurrences(of: #"(?i)\[\s*twist(ed)?\s*\]\s*"#, with: "", options: .regularExpression)
            cleaned = cleaned.replacingOccurrences(of: #"(?i)\(\s*twist(ed)?\s*\)\s*"#, with: "", options: .regularExpression)
            cleaned = cleaned.replacingOccurrences(of: #"(?i)\s+variant$"#, with: "", options: .regularExpression)
            cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
            self.title = cleaned.isEmpty ? pat : cleaned
        } else {
            self.title = pat
        }
        
        // 4. Decode Description (handles 'narrative', 'description', 'question')
        if let rawDesc = try? container.decodeIfPresent(String.self, forKey: .description), !rawDesc.isEmpty {
            self.description = rawDesc
        } else if let rawNarrative = try? container.decodeIfPresent(String.self, forKey: .narrative), !rawNarrative.isEmpty {
            self.description = rawNarrative
        } else if let rawQ = try? container.decodeIfPresent(String.self, forKey: .question), !rawQ.isEmpty {
            self.description = rawQ
        } else {
            self.description = "Select the optimal algorithmic approach:"
        }
        
        // 5. Decode Question Type (normalizes 'mcq' -> 'multiple_choice')
        let rawType = (try? container.decodeIfPresent(String.self, forKey: .type)) ?? "multiple_choice"
        if rawType == "mcq" || rawType == "approach_review" {
            self.type = "multiple_choice"
        } else {
            self.type = rawType
        }
        
        // 6. Decode Options
        self.options = try? container.decodeIfPresent([String].self, forKey: .options)
        
        // 7. Decode Correct Index
        self.correctIndex = (try? container.decodeIfPresent(Int.self, forKey: .correctIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .correct_index))
        
        // 8. Decode Correct Line Index (for bug hunt)
        self.correctLineIndex = (try? container.decodeIfPresent(Int.self, forKey: .correctLineIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .correct_line_index))
        
        // 9. Decode Explanation / Pro Tip
        var parsedExplanation: String? = try? container.decodeIfPresent(String.self, forKey: .explanation)
        if parsedExplanation == nil {
            parsedExplanation = try? container.decodeIfPresent(String.self, forKey: .pro_tip)
        }
        self.explanation = parsedExplanation
        
        // 10. Decode Code Snippet
        var parsedCode: String? = try? container.decodeIfPresent(String.self, forKey: .code)
        if parsedCode == nil {
            parsedCode = try? container.decodeIfPresent(String.self, forKey: .code_snippet)
        }
        self.code = parsedCode
        
        // 11. Decode Difficulty
        self.difficulty = (try? container.decodeIfPresent(String.self, forKey: .difficulty)) ?? "medium"
        
        // 12. Decode Code Inputs & Outputs
        var parsedInitialCode: String? = try? container.decodeIfPresent(String.self, forKey: .initialCode)
        if parsedInitialCode == nil {
            parsedInitialCode = try? container.decodeIfPresent(String.self, forKey: .initial_code)
        }
        self.initialCode = parsedInitialCode
        
        var parsedExpectedOutput: String? = try? container.decodeIfPresent(String.self, forKey: .expectedOutput)
        if parsedExpectedOutput == nil {
            parsedExpectedOutput = try? container.decodeIfPresent(String.self, forKey: .expected_output)
        }
        if parsedExpectedOutput == nil {
            parsedExpectedOutput = try? container.decodeIfPresent(String.self, forKey: .correct_answer)
        }
        if parsedExpectedOutput == nil {
            parsedExpectedOutput = try? container.decodeIfPresent(String.self, forKey: .answer)
        }
        self.expectedOutput = parsedExpectedOutput
        
        var parsedSurge: String? = try? container.decodeIfPresent(String.self, forKey: .companySurge)
        if parsedSurge == nil {
            parsedSurge = try? container.decodeIfPresent(String.self, forKey: .company_surge)
        }
        self.companySurge = parsedSurge
        
        self.parts = try? container.decodeIfPresent([ChallengePart].self, forKey: .parts)
        
        // 13. Decode Visual Tree / Graph Data
        var parsedTreeNodes: [Int?]? = try? container.decodeIfPresent([Int?].self, forKey: .treeNodes)
        if parsedTreeNodes == nil {
            parsedTreeNodes = try? container.decodeIfPresent([Int?].self, forKey: .tree_nodes)
        }
        self.treeNodes = parsedTreeNodes
        
        var parsedDiagramType: String? = try? container.decodeIfPresent(String.self, forKey: .diagramType)
        if parsedDiagramType == nil {
            parsedDiagramType = try? container.decodeIfPresent(String.self, forKey: .diagram_type)
        }
        if parsedDiagramType == nil && self.treeNodes != nil {
            parsedDiagramType = "binary_tree"
        }
        self.diagramType = parsedDiagramType
            
        var parsedDiagramData: [String: String]? = try? container.decodeIfPresent([String: String].self, forKey: .diagramData)
        if parsedDiagramData == nil {
            parsedDiagramData = try? container.decodeIfPresent([String: String].self, forKey: .diagram_data)
        }
        self.diagramData = parsedDiagramData
        
        var parsedLessonPayload: LessonPayload? = try? container.decodeIfPresent(LessonPayload.self, forKey: .lessonPayload)
        if parsedLessonPayload == nil {
            parsedLessonPayload = try? container.decodeIfPresent(LessonPayload.self, forKey: .lesson_payload)
        }
        self.lessonPayload = parsedLessonPayload
        self.followUp = try? container.decodeIfPresent(FollowUpPrompt.self, forKey: .followUp)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(description, forKey: .description)
        try container.encode(type, forKey: .type)
        try container.encodeIfPresent(options, forKey: .options)
        try container.encodeIfPresent(correctIndex, forKey: .correctIndex)
        try container.encodeIfPresent(correctLineIndex, forKey: .correctLineIndex)
        try container.encodeIfPresent(explanation, forKey: .explanation)
        try container.encodeIfPresent(code, forKey: .code)
        try container.encodeIfPresent(difficulty, forKey: .difficulty)
        try container.encodeIfPresent(pattern, forKey: .pattern)
        try container.encodeIfPresent(initialCode, forKey: .initialCode)
        try container.encodeIfPresent(expectedOutput, forKey: .expectedOutput)
        try container.encodeIfPresent(companySurge, forKey: .companySurge)
        try container.encodeIfPresent(parts, forKey: .parts)
        try container.encodeIfPresent(treeNodes, forKey: .treeNodes)
        try container.encodeIfPresent(diagramType, forKey: .diagramType)
        try container.encodeIfPresent(diagramData, forKey: .diagramData)
        try container.encodeIfPresent(lessonPayload, forKey: .lessonPayload)
        try container.encodeIfPresent(followUp, forKey: .followUp)
    }
    
    var isMultiPart: Bool {
        if let parts = parts, !parts.isEmpty {
            return true
        }
        return false
    }
    
    var isCloze: Bool {
        type == "cloze"
    }
    
    var isShortAnswer: Bool {
        type == "short_answer" || (type == "predict_output" && (options == nil || options?.isEmpty == true))
    }
    
    var isComplexity: Bool {
        type == "complexity"
    }
    
    var isOrdering: Bool {
        type == "ordering"
    }
    
    var isBugHunt: Bool {
        type == "bug_hunt"
    }
    
    var isLesson: Bool {
        type == "lesson" || lessonPayload != nil
    }
    
    /// Returns a copy with answer options shuffled (and correctIndex remapped) for
    /// choice-style questions, so the correct answer isn't always in the same slot.
    /// Complexity (fixed O() progression), ordering, bug hunt and lessons are left untouched.
    /// Multi-part questions store the opening question in `options` and follow-ups in `parts`, but the
    /// multi-part UI only renders `parts`. Fold the opening question in as part 1 so it's answerable.
    func normalizedMultiPart() -> Challenge {
        guard let parts, !parts.isEmpty, let options, !options.isEmpty,
              !parts.contains(where: { $0.partNumber == 1 }) else { return self }
        var copy = self
        let first = ChallengePart(id: id + "_p1", partNumber: 1, title: "", description: "",
                                  options: options, correctIndex: correctIndex,
                                  correctLineIndex: correctLineIndex, explanation: explanation)
        copy.parts = [first] + parts
        copy.options = nil
        copy.correctIndex = nil
        copy.explanation = nil
        return copy
    }
    
    func withShuffledOptions() -> Challenge {
        var copy = self
        if type == "multiple_choice" || type == "cloze" || type == "predict_output" {
            if let (options, index) = shuffleOptions(copy.options, correctIndex: copy.correctIndex) {
                copy.options = options
                copy.correctIndex = index
            }
        }
        if let parts = copy.parts {
            copy.parts = parts.map { part in
                var p = part
                if let (options, index) = shuffleOptions(p.options, correctIndex: p.correctIndex) {
                    p.options = options
                    p.correctIndex = index
                }
                return p
            }
        }
        return copy
    }
}

private func shuffleOptions(_ options: [String]?, correctIndex: Int?) -> ([String], Int)? {
    guard let options, options.count >= 2,
          let correctIndex, correctIndex >= 0, correctIndex < options.count else { return nil }
    let order = Array(options.indices).shuffled()
    guard let newCorrect = order.firstIndex(of: correctIndex) else { return nil }
    return (order.map { options[$0] }, newCorrect)
}

// MARK: - Lesson & Animation Visualizer Data Models

struct VisualizerStep: Identifiable, Codable, Equatable, Hashable {
    var id: String { "step_\(stepIndex)" }
    var stepIndex: Int
    var leftIndex: Int?
    var rightIndex: Int?
    var midIndex: Int?
    var highlightIndices: [Int]?
    var treeActiveNode: Int?
    var treeVisitedNodes: [Int]?
    var stackItems: [String]?
    var dpValues: [Int]?
    var annotation: String
    var stateSummary: String?
    
    enum CodingKeys: String, CodingKey {
        case stepIndex, step_index
        case leftIndex, left_index
        case rightIndex, right_index
        case midIndex, mid_index
        case highlightIndices, highlight_indices
        case treeActiveNode, tree_active_node
        case treeVisitedNodes, tree_visited_nodes
        case stackItems, stack_items
        case dpValues, dp_values
        case annotation
        case stateSummary, state_summary
    }
    
    init(
        stepIndex: Int,
        leftIndex: Int? = nil,
        rightIndex: Int? = nil,
        midIndex: Int? = nil,
        highlightIndices: [Int]? = nil,
        treeActiveNode: Int? = nil,
        treeVisitedNodes: [Int]? = nil,
        stackItems: [String]? = nil,
        dpValues: [Int]? = nil,
        annotation: String,
        stateSummary: String? = nil
    ) {
        self.stepIndex = stepIndex
        self.leftIndex = leftIndex
        self.rightIndex = rightIndex
        self.midIndex = midIndex
        self.highlightIndices = highlightIndices
        self.treeActiveNode = treeActiveNode
        self.treeVisitedNodes = treeVisitedNodes
        self.stackItems = stackItems
        self.dpValues = dpValues
        self.annotation = annotation
        self.stateSummary = stateSummary
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.stepIndex = (try? container.decode(Int.self, forKey: .stepIndex))
            ?? (try? container.decode(Int.self, forKey: .step_index))
            ?? 0
        self.leftIndex = (try? container.decodeIfPresent(Int.self, forKey: .leftIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .left_index))
        self.rightIndex = (try? container.decodeIfPresent(Int.self, forKey: .rightIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .right_index))
        self.midIndex = (try? container.decodeIfPresent(Int.self, forKey: .midIndex))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .mid_index))
        self.highlightIndices = (try? container.decodeIfPresent([Int].self, forKey: .highlightIndices))
            ?? (try? container.decodeIfPresent([Int].self, forKey: .highlight_indices))
        self.treeActiveNode = (try? container.decodeIfPresent(Int.self, forKey: .treeActiveNode))
            ?? (try? container.decodeIfPresent(Int.self, forKey: .tree_active_node))
        self.treeVisitedNodes = (try? container.decodeIfPresent([Int].self, forKey: .treeVisitedNodes))
            ?? (try? container.decodeIfPresent([Int].self, forKey: .tree_visited_nodes))
        self.stackItems = (try? container.decodeIfPresent([String].self, forKey: .stackItems))
            ?? (try? container.decodeIfPresent([String].self, forKey: .stack_items))
        self.dpValues = (try? container.decodeIfPresent([Int].self, forKey: .dpValues))
            ?? (try? container.decodeIfPresent([Int].self, forKey: .dp_values))
        self.annotation = (try? container.decodeIfPresent(String.self, forKey: .annotation)) ?? ""
        self.stateSummary = (try? container.decodeIfPresent(String.self, forKey: .stateSummary))
            ?? (try? container.decodeIfPresent(String.self, forKey: .state_summary))
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(stepIndex, forKey: .stepIndex)
        try container.encodeIfPresent(leftIndex, forKey: .leftIndex)
        try container.encodeIfPresent(rightIndex, forKey: .rightIndex)
        try container.encodeIfPresent(midIndex, forKey: .midIndex)
        try container.encodeIfPresent(highlightIndices, forKey: .highlightIndices)
        try container.encodeIfPresent(treeActiveNode, forKey: .treeActiveNode)
        try container.encodeIfPresent(treeVisitedNodes, forKey: .treeVisitedNodes)
        try container.encodeIfPresent(stackItems, forKey: .stackItems)
        try container.encodeIfPresent(dpValues, forKey: .dpValues)
        try container.encode(annotation, forKey: .annotation)
        try container.encodeIfPresent(stateSummary, forKey: .stateSummary)
    }
}

struct LessonPayload: Codable, Equatable, Hashable {
    var visualizerType: String // "two_pointers", "sliding_window", "binary_search", "stack", "tree_traversal", "dp_grid", "linked_list", "general"
    var arrayItems: [Int]?
    var target: Int?
    var steps: [VisualizerStep]?
    var coreIntuition: String?
    var recipeSteps: [String]?
    var pitfalls: [String]?
    var codeTemplate: String?
    var complexityNote: String?
    /// Signals in a problem statement that point to this pattern ("contiguous subarray", "sorted input"...).
    var whenToUse: [String]?
    /// Graph visualizer: undirected edges between node indices of `arrayItems`.
    var edges: [[Int]]?
    /// Interval visualizer: [start, end] pairs.
    var intervals: [[Int]]?
    /// Tree visualizer: level-order values (nil = missing child).
    var treeNodes: [Int?]?
    
    enum CodingKeys: String, CodingKey {
        case whenToUse, when_to_use, edges, intervals, treeNodes, tree_nodes
        case visualizerType, visualizer_type
        case arrayItems, array_items
        case target
        case steps
        case coreIntuition, core_intuition
        case recipeSteps, recipe_steps
        case pitfalls
        case codeTemplate, code_template
        case complexityNote, complexity_note
    }
    
    init(
        visualizerType: String,
        arrayItems: [Int]? = nil,
        target: Int? = nil,
        steps: [VisualizerStep]? = nil,
        coreIntuition: String? = nil,
        recipeSteps: [String]? = nil,
        pitfalls: [String]? = nil,
        codeTemplate: String? = nil,
        complexityNote: String? = nil,
        whenToUse: [String]? = nil,
        edges: [[Int]]? = nil,
        intervals: [[Int]]? = nil,
        treeNodes: [Int?]? = nil
    ) {
        self.whenToUse = whenToUse
        self.edges = edges
        self.intervals = intervals
        self.treeNodes = treeNodes
        self.visualizerType = visualizerType
        self.arrayItems = arrayItems
        self.target = target
        self.steps = steps
        self.coreIntuition = coreIntuition
        self.recipeSteps = recipeSteps
        self.pitfalls = pitfalls
        self.codeTemplate = codeTemplate
        self.complexityNote = complexityNote
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.visualizerType = (try? container.decodeIfPresent(String.self, forKey: .visualizerType))
            ?? (try? container.decodeIfPresent(String.self, forKey: .visualizer_type))
            ?? "general"
        self.arrayItems = (try? container.decodeIfPresent([Int].self, forKey: .arrayItems))
            ?? (try? container.decodeIfPresent([Int].self, forKey: .array_items))
        self.target = try? container.decodeIfPresent(Int.self, forKey: .target)
        self.steps = try? container.decodeIfPresent([VisualizerStep].self, forKey: .steps)
        self.coreIntuition = (try? container.decodeIfPresent(String.self, forKey: .coreIntuition))
            ?? (try? container.decodeIfPresent(String.self, forKey: .core_intuition))
        self.recipeSteps = (try? container.decodeIfPresent([String].self, forKey: .recipeSteps))
            ?? (try? container.decodeIfPresent([String].self, forKey: .recipe_steps))
        self.pitfalls = try? container.decodeIfPresent([String].self, forKey: .pitfalls)
        self.codeTemplate = (try? container.decodeIfPresent(String.self, forKey: .codeTemplate))
            ?? (try? container.decodeIfPresent(String.self, forKey: .code_template))
        self.complexityNote = (try? container.decodeIfPresent(String.self, forKey: .complexityNote))
            ?? (try? container.decodeIfPresent(String.self, forKey: .complexity_note))
        self.whenToUse = (try? container.decodeIfPresent([String].self, forKey: .whenToUse))
            ?? (try? container.decodeIfPresent([String].self, forKey: .when_to_use))
        self.edges = try? container.decodeIfPresent([[Int]].self, forKey: .edges)
        self.intervals = try? container.decodeIfPresent([[Int]].self, forKey: .intervals)
        self.treeNodes = (try? container.decodeIfPresent([Int?].self, forKey: .treeNodes))
            ?? (try? container.decodeIfPresent([Int?].self, forKey: .tree_nodes))
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(visualizerType, forKey: .visualizerType)
        try container.encodeIfPresent(arrayItems, forKey: .arrayItems)
        try container.encodeIfPresent(target, forKey: .target)
        try container.encodeIfPresent(steps, forKey: .steps)
        try container.encodeIfPresent(coreIntuition, forKey: .coreIntuition)
        try container.encodeIfPresent(recipeSteps, forKey: .recipeSteps)
        try container.encodeIfPresent(pitfalls, forKey: .pitfalls)
        try container.encodeIfPresent(codeTemplate, forKey: .codeTemplate)
        try container.encodeIfPresent(complexityNote, forKey: .complexityNote)
        try container.encodeIfPresent(whenToUse, forKey: .whenToUse)
        try container.encodeIfPresent(edges, forKey: .edges)
        try container.encodeIfPresent(intervals, forKey: .intervals)
        try container.encodeIfPresent(treeNodes, forKey: .treeNodes)
    }
}

// MARK: - Anti-Leak Option Sanitizer

extension Challenge {
    /// Sanitizes option choices to remove giveaway complexity labels (e.g. "— O(1) space", " - O(n)", " (O(n log n))")
    /// and strips any giveaway meta-labels in title (e.g. "[TWIST]", "[Twist]", "Variant").
    func sanitizedForAntiLeak() -> Challenge {
        var copy = self
        
        // Strip [TWIST], [Twist], [TWISTED], (Twist), and trailing Variant from main title
        var cleanTitle = copy.title
        cleanTitle = cleanTitle.replacingOccurrences(of: #"(?i)\[\s*twist(ed)?\s*\]\s*"#, with: "", options: .regularExpression)
        cleanTitle = cleanTitle.replacingOccurrences(of: #"(?i)\(\s*twist(ed)?\s*\)\s*"#, with: "", options: .regularExpression)
        cleanTitle = cleanTitle.replacingOccurrences(of: #"(?i)\s+variant$"#, with: "", options: .regularExpression)
        cleanTitle = cleanTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty {
            copy.title = cleanTitle
        }
        
        // Strip meta-referencing phrases from description so questions stand on their own
        var cleanDesc = copy.description
        cleanDesc = cleanDesc.replacingOccurrences(of: #"(?i)\bthe same\b"#, with: "a", options: .regularExpression)
        cleanDesc = cleanDesc.replacingOccurrences(of: #"(?i)\bas seen (before|previously),?\s*"#, with: "", options: .regularExpression)
        cleanDesc = cleanDesc.replacingOccurrences(of: #"(?i)\bin this (modified|follow-up) (scenario|version|question),?\s*"#, with: "", options: .regularExpression)
        copy.description = cleanDesc
        
        // Don't strip if this is a dedicated complexity question whose options are ["O(1)", "O(n)", ...]
        if copy.isComplexity {
            return copy
        }
        
        if let opts = copy.options {
            copy.options = opts.map { sanitizeOptionText($0) }
        }
        
        if let parts = copy.parts {
            copy.parts = parts.map { part in
                var p = part
                var pTitle = p.title
                pTitle = pTitle.replacingOccurrences(of: #"(?i)\[\s*twist(ed)?\s*\]\s*"#, with: "", options: .regularExpression)
                pTitle = pTitle.replacingOccurrences(of: #"(?i)\(\s*twist(ed)?\s*\)\s*"#, with: "", options: .regularExpression)
                pTitle = pTitle.replacingOccurrences(of: #"(?i)\s+variant$"#, with: "", options: .regularExpression)
                pTitle = pTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                if !pTitle.isEmpty {
                    p.title = pTitle
                }
                if let pOpts = p.options {
                    p.options = pOpts.map { sanitizeOptionText($0) }
                }
                return p
            }
        }
        
        return copy
    }
}

private func sanitizeOptionText(_ text: String) -> String {
    var cleaned = text
    // Regex replace trailing complexity annotations like " — O(1) space", " - O(n)", " — O(n log n) setup", " (O(1))"
    let complexityPattern = #"\s*([—–-]\s*O\([^)]+\)(\s+space|\s+setup|\s+time)?|\(O\([^)]+\)\))"#
    if let regex = try? NSRegularExpression(pattern: complexityPattern, options: [.caseInsensitive]) {
        cleaned = regex.stringByReplacingMatches(in: cleaned, options: [], range: NSRange(location: 0, length: cleaned.utf16.count), withTemplate: "")
    }
    
    // Strip explanatory / comparative clauses (e.g. ", whereas a Hash Map only supports...")
    if let whereasRange = cleaned.range(of: #",?\s+whereas\s+.*$"#, options: [.regularExpression, .caseInsensitive]) {
        cleaned.removeSubrange(whereasRange)
    }
    
    // Clean up internal dead giveaways
    cleaned = cleaned.replacingOccurrences(of: " for O(1) lookups", with: " for instant membership lookups", options: .caseInsensitive)
    cleaned = cleaned.replacingOccurrences(of: " in O(1) time", with: " efficiently", options: .caseInsensitive)
    
    return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
}
