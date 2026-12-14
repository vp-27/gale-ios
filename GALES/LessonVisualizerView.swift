import SwiftUI

/// Step-by-step animated visualizer for masterclass lessons.
/// Tap the stage (or the arrows) to advance one step. Each pattern gets its own canvas so the
/// picture matches the idea: pointers on arrays, a growing hash table, a DP row filling in,
/// links flipping in a linked list, BFS spreading through a graph, intervals merging on a timeline.
struct LessonVisualizerView: View {
    let payload: LessonPayload
    var zone: ZoneType = .product
    var surge: CompanySurge = .none
    var isLightMode: Bool = false

    @State private var stepIndex: Int = 0

    private var steps: [VisualizerStep] { payload.steps ?? [] }
    private var step: VisualizerStep? { steps.indices.contains(stepIndex) ? steps[stepIndex] : nil }
    private var isLastStep: Bool { stepIndex >= steps.count - 1 }

    // MARK: Theme

    private var accent: Color { surge != .none ? surge.primaryColor : zone.primaryColor(isLightMode: isLightMode) }
    private var textPrimary: Color { surge != .none ? surge.surgeTextPrimary : zone.textPrimaryColor(isLightMode: isLightMode) }
    private var textSecondary: Color { surge != .none ? surge.surgeTextSecondary : zone.textSecondaryColor(isLightMode: isLightMode) }
    private var isDarkSurface: Bool { surge != .none ? !surge.isLightSurge : (!isLightMode || zone.forcesDarkMode) }
    private var stageBackground: Color { isDarkSurface ? Color.white.opacity(0.06) : Color.black.opacity(0.04) }
    private var cellBackground: Color { isDarkSurface ? Color.white.opacity(0.08) : Color.white }
    private var cornerRadius: CGFloat { zone == .product ? 6 : (zone == .terminal ? 2 : 14) }

    private let leftColor = Color.cyan
    private let rightColor = Color.orange
    private let goodColor = Color.green

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            stage
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .padding(.horizontal, 12)
                .background(RoundedRectangle(cornerRadius: cornerRadius).fill(stageBackground))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(accent.opacity(0.25), lineWidth: 1))
                .contentShape(Rectangle())
                .onTapGesture { advance() }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: stepIndex)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(step?.annotation ?? "Visualizer")
                .accessibilityHint(isLastStep ? "Last step" : "Double tap for the next step")
                .accessibilityAddTraits(.isButton)

            if let step {
                VStack(alignment: .leading, spacing: 6) {
                    if let summary = step.stateSummary, !summary.isEmpty {
                        Text(summary)
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundColor(accent)
                    }
                    Text(step.annotation)
                        .font(.system(size: CardType.body, weight: .medium))
                        .foregroundColor(textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .id(stepIndex)
                .transition(.opacity)
            }

            controls
        }
        .onChange(of: payload) { _ in stepIndex = 0 }
        #if DEBUG
        .onAppear { stepIndex = min(max(0, UserDefaults.standard.integer(forKey: "debugLessonStep")), max(0, steps.count - 1)) }
        #endif
    }

    private var controls: some View {
        // Lesson pages already have Back/Next, so the visual only has step dots (tap the picture to advance).
        HStack(spacing: 12) {
            Label(isLastStep ? "Last step" : "Tap the picture for the next step", systemImage: "hand.tap.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(textSecondary)

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                ForEach(steps.indices, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= stepIndex ? accent : accent.opacity(0.22))
                        .frame(width: idx == stepIndex ? 18 : 7, height: 7)
                        .onTapGesture { go(to: idx) }
                }
            }

            if isLastStep && steps.count > 1 {
                stepButton(symbol: "arrow.counterclockwise", enabled: true) { go(to: 0) }
                    .accessibilityLabel("Replay")
            }
        }
    }

    private func stepButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(enabled ? textPrimary : textSecondary.opacity(0.35))
                .frame(width: 40, height: 40)
                .background(Circle().fill(cellBackground))
                .overlay(Circle().stroke(accent.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func advance() {
        guard !isLastStep else { return }
        go(to: stepIndex + 1)
    }

    private func go(to idx: Int) {
        guard steps.indices.contains(idx), idx != stepIndex else { return }
        HapticManager.shared.selection()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { stepIndex = idx }
    }

    // MARK: Stage dispatcher

    @ViewBuilder
    private var stage: some View {
        switch payload.visualizerType.lowercased().replacingOccurrences(of: "-", with: "_") {
        case "two_pointers": twoPointersCanvas
        case "sliding_window": slidingWindowCanvas
        case "binary_search": binarySearchCanvas
        case "stack", "monotonic_stack", "queue": stackCanvas
        case "tree_traversal", "tree", "binary_tree": treeCanvas
        case "hash_map", "hashmap": hashMapCanvas
        case "dp_table", "dp_grid", "dynamic_programming", "dp": dpCanvas
        case "linked_list": linkedListCanvas
        case "graph", "graph_bfs": graphCanvas
        case "intervals", "interval": intervalsCanvas
        case "complexity", "big_o": complexityCanvas
        default: arrayStrip(items: payload.arrayItems ?? [], highlight: Set(step?.highlightIndices ?? []))
        }
    }

    // MARK: Shared array strip

    private struct Marker { let label: String; let color: Color }

    private func arrayStrip(items: [Int],
                            markers: [Int: [Marker]] = [:],
                            fill: @escaping (Int) -> Color? = { _ in nil },
                            dim: @escaping (Int) -> Bool = { _ in false },
                            highlight: Set<Int> = []) -> some View {
        HStack(spacing: 5) {
            ForEach(items.indices, id: \.self) { idx in
                let tint = fill(idx) ?? (highlight.contains(idx) ? accent : nil)
                VStack(spacing: 4) {
                    // Pointer labels above the cell
                    VStack(spacing: 0) {
                        if let marks = markers[idx], !marks.isEmpty {
                            Text(marks.map(\.label).joined(separator: ","))
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(marks.count > 1 ? accent : marks[0].color)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Image(systemName: "arrowtriangle.down.fill")
                                .font(.system(size: 7))
                                .foregroundColor(marks.count > 1 ? accent : marks[0].color)
                        }
                    }
                    .frame(height: 22, alignment: .bottom)

                    Text("\(items[idx])")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .foregroundColor(tint != nil ? .white : textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(RoundedRectangle(cornerRadius: 8).fill(tint?.opacity(0.85) ?? cellBackground))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(tint ?? accent.opacity(0.2), lineWidth: tint != nil ? 2 : 1))
                        .opacity(dim(idx) ? 0.3 : 1)

                    Text("\(idx)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundColor(textSecondary)
                }
            }
        }
    }

    private func markers(_ pairs: [(Int?, Marker)]) -> [Int: [Marker]] {
        var out: [Int: [Marker]] = [:]
        for (idx, marker) in pairs { if let idx { out[idx, default: []].append(marker) } }
        return out
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .black, design: .monospaced))
            .foregroundColor(textSecondary)
    }

    // MARK: 1. Two pointers

    private var twoPointersCanvas: some View {
        let items = payload.arrayItems ?? []
        let l = step?.leftIndex, r = step?.rightIndex
        return VStack(spacing: 10) {
            arrayStrip(items: items,
                       markers: markers([(l, Marker(label: "L", color: leftColor)), (r, Marker(label: "R", color: rightColor))]),
                       fill: { $0 == l ? leftColor : ($0 == r ? rightColor : nil) },
                       dim: { idx in
                           guard let l, let r else { return false }
                           return idx < min(l, r) || idx > max(l, r)
                       },
                       highlight: Set(step?.highlightIndices ?? []))
            if let target = payload.target { caption("TARGET \(target)") }
        }
    }

    // MARK: 2. Sliding window

    private var slidingWindowCanvas: some View {
        let items = payload.arrayItems ?? []
        let l = step?.leftIndex ?? 0, r = step?.rightIndex ?? 0
        let sum = items.indices.filter { $0 >= l && $0 <= r }.map { items[$0] }.reduce(0, +)
        return VStack(spacing: 10) {
            arrayStrip(items: items,
                       markers: markers([(l, Marker(label: "L", color: leftColor)), (r, Marker(label: "R", color: rightColor))]),
                       fill: { ($0 >= l && $0 <= r) ? accent : nil },
                       dim: { $0 < l || $0 > r })
            HStack(spacing: 14) {
                caption("WINDOW SUM \(sum)")
                if let target = payload.target { caption("TARGET ≥ \(target)") }
                caption("LEN \(r - l + 1)")
            }
        }
    }

    // MARK: 3. Binary search

    private var binarySearchCanvas: some View {
        let items = payload.arrayItems ?? []
        let lo = step?.leftIndex ?? 0, hi = step?.rightIndex ?? max(0, items.count - 1)
        let mid = step?.midIndex ?? (lo + hi) / 2
        return VStack(spacing: 10) {
            arrayStrip(items: items,
                       markers: markers([(lo, Marker(label: "lo", color: leftColor)), (mid, Marker(label: "mid", color: goodColor)), (hi, Marker(label: "hi", color: rightColor))]),
                       fill: { $0 == mid ? goodColor : nil },
                       dim: { $0 < lo || $0 > hi })
            if let target = payload.target { caption("LOOKING FOR \(target)") }
        }
    }

    // MARK: 4. Stack

    private var stackCanvas: some View {
        let stack = step?.stackItems ?? []
        let items = payload.arrayItems ?? []
        return VStack(spacing: 14) {
            if !items.isEmpty {
                arrayStrip(items: items,
                           markers: markers([(step?.leftIndex, Marker(label: "i", color: rightColor))]),
                           fill: { $0 == step?.leftIndex ? rightColor : nil },
                           dim: { idx in (step?.leftIndex).map { idx > $0 } ?? false })
            }
            HStack(alignment: .bottom, spacing: 16) {
                VStack(spacing: 4) {
                    caption("TOP")
                    VStack(spacing: 4) {
                        if stack.isEmpty {
                            Text("empty").font(.system(size: 12, design: .monospaced)).foregroundColor(textSecondary).frame(height: 32)
                        }
                        ForEach(Array(stack.enumerated().reversed()), id: \.offset) { offset, item in
                            Text(item)
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .foregroundColor(offset == stack.count - 1 ? .white : textPrimary)
                                .frame(width: 96, height: 32)
                                .background(RoundedRectangle(cornerRadius: 6).fill(offset == stack.count - 1 ? accent : cellBackground))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(accent.opacity(0.5), lineWidth: 1))
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    .padding(6)
                    .overlay(
                        UnevenRoundedRectangle(bottomLeadingRadius: 8, bottomTrailingRadius: 8)
                            .stroke(accent.opacity(0.6), lineWidth: 2)
                            .mask(Rectangle().padding(.top, 8))
                    )
                }
                VStack(alignment: .leading, spacing: 6) {
                    caption("SIZE \(stack.count)")
                    if let top = stack.last { caption("PEEK \(top)") }
                }
            }
        }
    }

    // MARK: 5. Tree (real level-order layout)

    private var treeCanvas: some View {
        let nodes: [Int?] = payload.treeNodes ?? (payload.arrayItems ?? []).map { Optional($0) }
        let active = step?.treeActiveNode
        let visited = step?.treeVisitedNodes ?? []
        let levels = max(1, Int(ceil(log2(Double(nodes.count + 1)))))
        return VStack(spacing: 12) {
            GeometryReader { geo in
                let levelHeight = (geo.size.height - 40) / CGFloat(max(1, levels - 1))
                let position: (Int) -> CGPoint = { idx in
                    let level = Int(floor(log2(Double(idx + 1))))
                    let posInLevel = idx - ((1 << level) - 1)
                    let slots = CGFloat(1 << level)
                    return CGPoint(x: geo.size.width * (CGFloat(posInLevel) + 0.5) / slots,
                                   y: 20 + CGFloat(level) * levelHeight)
                }
                ZStack {
                    Path { path in
                        for idx in nodes.indices where nodes[idx] != nil && idx > 0 && nodes[(idx - 1) / 2] != nil {
                            path.move(to: position((idx - 1) / 2))
                            path.addLine(to: position(idx))
                        }
                    }
                    .stroke(accent.opacity(0.35), lineWidth: 2)

                    ForEach(nodes.indices, id: \.self) { idx in
                        if let value = nodes[idx] {
                            let isActive = value == active
                            let isVisited = visited.contains(value)
                            Text("\(value)")
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .foregroundColor(isActive || isVisited ? .white : textPrimary)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(isActive ? goodColor : (isVisited ? accent.opacity(0.8) : cellBackground)))
                                .overlay(Circle().stroke(isActive ? goodColor : accent.opacity(0.4), lineWidth: isActive ? 3 : 1.5))
                                .scaleEffect(isActive ? 1.15 : 1)
                                .position(position(idx))
                        }
                    }
                }
            }
            .frame(height: CGFloat(levels) * 62)

            outputRow(label: "VISITED", values: visited.map(String.init))
        }
    }

    private func outputRow(label: String, values: [String]) -> some View {
        HStack(spacing: 6) {
            caption(label)
            if values.isEmpty {
                caption("—")
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(Array(values.enumerated()), id: \.offset) { _, v in
                            Text(v)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(accent.opacity(0.18)))
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 6. Hash map (array scan + growing table)

    private var hashMapCanvas: some View {
        let items = payload.arrayItems ?? []
        let i = step?.leftIndex
        let found = Set(step?.highlightIndices ?? [])
        let entries = step?.stackItems ?? []
        return VStack(spacing: 14) {
            arrayStrip(items: items,
                       markers: markers([(i, Marker(label: "i", color: rightColor))]),
                       fill: { found.contains($0) ? goodColor : ($0 == i ? rightColor : nil) },
                       dim: { idx in i.map { idx > $0 } ?? false })
            VStack(alignment: .leading, spacing: 6) {
                caption("HASH MAP  (value → index)")
                if entries.isEmpty {
                    caption("{ }")
                } else {
                    FlowLayout(spacing: 6) {
                        ForEach(Array(entries.enumerated()), id: \.offset) { offset, entry in
                            Text(entry)
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundColor(offset == entries.count - 1 ? .white : textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 6).fill(offset == entries.count - 1 ? accent : cellBackground))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(accent.opacity(0.4), lineWidth: 1))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let target = payload.target { caption("TARGET \(target)") }
        }
    }

    // MARK: 7. DP table (row filling left to right)

    private var dpCanvas: some View {
        let count = max(payload.arrayItems?.count ?? 0, step?.dpValues?.count ?? 0)
        let values = step?.dpValues ?? []
        let current = step?.leftIndex
        let deps = Set(step?.highlightIndices ?? [])
        return VStack(spacing: 10) {
            HStack(spacing: 5) {
                ForEach(0..<count, id: \.self) { idx in
                    let isCurrent = idx == current
                    let isDep = deps.contains(idx)
                    let tint: Color? = isCurrent ? goodColor : (isDep ? rightColor : nil)
                    VStack(spacing: 4) {
                        Text("dp[\(idx)]")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(idx < values.count ? "\(values[idx])" : "?")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .minimumScaleFactor(0.6)
                            .foregroundColor(tint != nil ? .white : (idx < values.count ? textPrimary : textSecondary.opacity(0.5)))
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(RoundedRectangle(cornerRadius: 8).fill(tint?.opacity(0.85) ?? cellBackground))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(tint ?? accent.opacity(0.2), lineWidth: tint != nil ? 2 : 1))
                    }
                }
            }
            HStack(spacing: 12) {
                Label("current", systemImage: "square.fill").foregroundColor(goodColor)
                Label("depends on", systemImage: "square.fill").foregroundColor(rightColor)
            }
            .font(.system(size: 11, weight: .bold))
        }
    }

    // MARK: 8. Linked list reversal

    private var linkedListCanvas: some View {
        let items = payload.arrayItems ?? []
        let prev = step?.leftIndex.flatMap { $0 >= 0 ? $0 : nil }
        let curr = step?.rightIndex ?? 0
        return VStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { idx in
                    let tint: Color? = idx == curr ? rightColor : (idx == prev ? leftColor : nil)
                    VStack(spacing: 4) {
                        VStack(spacing: 0) {
                            if idx == prev || idx == curr {
                                Text(idx == curr ? "curr" : "prev")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(tint)
                                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 7)).foregroundColor(tint)
                            }
                        }
                        .frame(height: 22, alignment: .bottom)
                        Text("\(items[idx])")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundColor(tint != nil ? .white : textPrimary)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(tint?.opacity(0.85) ?? cellBackground))
                            .overlay(Circle().stroke(tint ?? accent.opacity(0.4), lineWidth: 1.5))
                    }
                    if idx < items.count - 1 {
                        // Links before `curr - 1` are already reversed; the one at curr-1 -> curr is being cut.
                        let symbol = idx + 1 < curr ? "arrow.left" : (idx + 1 == curr ? "scissors" : "arrow.right")
                        Image(systemName: symbol)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(idx + 1 < curr ? goodColor : textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 22)
                    }
                }
            }
            caption(prev == nil ? "prev = None" : "reversed so far: \((0...(prev ?? 0)).reversed().map { "\(items[$0])" }.joined(separator: " → "))")
        }
    }

    // MARK: 9. Graph BFS (nodes on a circle)

    private var graphCanvas: some View {
        let labels = payload.arrayItems ?? []
        let edges = payload.edges ?? []
        let active = step?.treeActiveNode
        let visited = Set(step?.treeVisitedNodes ?? [])
        let queue = step?.stackItems ?? []
        return VStack(spacing: 12) {
            GeometryReader { geo in
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                let radius = min(geo.size.width, geo.size.height) / 2 - 26
                let position: (Int) -> CGPoint = { idx in
                    let angle = -Double.pi / 2 + Double(idx) * 2 * .pi / Double(max(1, labels.count))
                    return CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
                }
                ZStack {
                    ForEach(edges.indices, id: \.self) { e in
                        if edges[e].count == 2, labels.indices.contains(edges[e][0]), labels.indices.contains(edges[e][1]) {
                            let both = visited.contains(edges[e][0]) && visited.contains(edges[e][1])
                            Path { p in
                                p.move(to: position(edges[e][0]))
                                p.addLine(to: position(edges[e][1]))
                            }
                            .stroke(both ? accent.opacity(0.8) : accent.opacity(0.25), lineWidth: both ? 3 : 2)
                        }
                    }
                    ForEach(labels.indices, id: \.self) { idx in
                        let isActive = idx == active
                        let isVisited = visited.contains(idx)
                        Text("\(labels[idx])")
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundColor(isActive || isVisited ? .white : textPrimary)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(isActive ? goodColor : (isVisited ? accent.opacity(0.8) : cellBackground)))
                            .overlay(Circle().stroke(isActive ? goodColor : accent.opacity(0.4), lineWidth: isActive ? 3 : 1.5))
                            .scaleEffect(isActive ? 1.15 : 1)
                            .position(position(idx))
                    }
                }
            }
            .frame(height: 190)
            outputRow(label: "QUEUE", values: queue)
        }
    }

    // MARK: 11. Big-O growth bars (steps for n = target)

    private var complexityCanvas: some View {
        let labels = ["O(1)", "O(log n)", "O(n)", "O(n log n)", "O(n²)"]
        let values = payload.arrayItems ?? [1, 4, 16, 64, 256]
        let shown = Set(step?.highlightIndices ?? [])
        let current = step?.highlightIndices?.max()
        let maxV = Double(values.max() ?? 1)
        return VStack(alignment: .leading, spacing: 10) {
            caption("STEPS FOR n = \(payload.target ?? 16)")
            ForEach(Array(zip(labels, values).enumerated()), id: \.offset) { idx, pair in
                let isShown = shown.contains(idx)
                HStack(spacing: 10) {
                    Text(pair.0)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(isShown ? textPrimary : textSecondary.opacity(0.4))
                        .frame(width: 86, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(idx == current ? rightColor : accent.opacity(isShown ? 0.6 : 0.12))
                            .frame(width: isShown ? max(6, geo.size.width * CGFloat(Double(pair.1) / maxV)) : 6)
                    }
                    .frame(height: 18)
                    Text(isShown ? "\(pair.1)" : "")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(textPrimary)
                        .frame(width: 34, alignment: .trailing)
                }
            }
        }
    }

    // MARK: 10. Intervals on a timeline

    private var intervalsCanvas: some View {
        let intervals = payload.intervals ?? []
        let lo = intervals.compactMap(\.first).min() ?? 0
        let hi = intervals.compactMap(\.last).max() ?? 1
        let span = CGFloat(max(1, hi - lo))
        let current = Set(step?.highlightIndices ?? [])
        let merged = step?.stackItems ?? []
        return VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(intervals.indices, id: \.self) { idx in
                        if intervals[idx].count == 2 {
                            let start = CGFloat(intervals[idx][0] - lo) / span * geo.size.width
                            let width = max(24, CGFloat(intervals[idx][1] - intervals[idx][0]) / span * geo.size.width)
                            let isCurrent = current.contains(idx)
                            Text("\(intervals[idx][0])–\(intervals[idx][1])")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(isCurrent ? .white : textPrimary)
                                .frame(width: width, height: 26)
                                .background(RoundedRectangle(cornerRadius: 6).fill(isCurrent ? rightColor : accent.opacity(0.25)))
                                .offset(x: min(start, geo.size.width - width))
                        }
                    }
                }
            }
            .frame(height: CGFloat(intervals.count) * 34)
            HStack {
                caption("\(lo)")
                Spacer()
                caption("\(hi)")
            }
            outputRow(label: "MERGED", values: merged)
        }
    }
}
