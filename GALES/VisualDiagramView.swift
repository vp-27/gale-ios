import SwiftUI

/// Interactive Visual Tree & Graph Diagram Component for Algorithmic Challenges (LeetCode Style)
struct VisualDiagramView: View {
    let treeNodes: [Int?]?
    var diagramType: String = "binary_tree"
    var zone: ZoneType = .product
    var surge: CompanySurge = .none
    var isLightMode: Bool = false
    var nodeAnnotations: [String: String]? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header badge for visual diagram
            HStack(spacing: 6) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(accentColor)
                
                Text(diagramHeaderLabel)
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundColor(accentColor)
                    .tracking(0.5)
                
                Spacer()
                
                Text("VISUAL INPUT")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(accentColor.opacity(0.7))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.12))
                    .cornerRadius(4)
            }
            
            // Tree Canvas
            if let nodes = treeNodes, !nodes.isEmpty {
                BinaryTreeCanvasView(
                    nodes: nodes,
                    accentColor: accentColor,
                    isLightMode: isLightMode,
                    zone: zone,
                    annotations: nodeAnnotations
                )
                .frame(maxWidth: .infinity)
                .frame(height: dynamicTreeHeight(nodeCount: nodes.count))
                .background(canvasBackgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: zone == .product ? 4 : (zone == .terminal ? 2 : 12)))
                .overlay(
                    RoundedRectangle(cornerRadius: zone == .product ? 4 : (zone == .terminal ? 2 : 12))
                        .stroke(accentColor.opacity(0.3), lineWidth: zone == .product ? 1.5 : 1)
                )
            }
        }
        .padding(.vertical, 4)
    }
    
    private var diagramHeaderLabel: String {
        switch diagramType {
        case "binary_tree": return "BINARY TREE STRUCTURE"
        case "bst": return "BINARY SEARCH TREE"
        case "graph": return "GRAPH TOPOLOGY"
        default: return "DATA STRUCTURE DIAGRAM"
        }
    }
    
    private var accentColor: Color {
        if surge != .none {
            return surge.primaryColor
        }
        return zone.primaryColor(isLightMode: isLightMode)
    }
    
    private var canvasBackgroundColor: Color {
        if surge != .none {
            return surge.isLightSurge ? Color(white: 0.94) : Color(white: 0.05)
        }
        switch zone {
        case .product: return isLightMode ? Color(red: 0.95, green: 0.95, blue: 0.93) : Color(white: 0.07)
        case .data: return isLightMode ? Color(red: 0.92, green: 0.95, blue: 0.92) : Color(red: 0.02, green: 0.08, blue: 0.04)
        case .cloud: return isLightMode ? Color(red: 0.93, green: 0.95, blue: 0.98) : Color(red: 0.03, green: 0.07, blue: 0.14)
        case .ai: return Color(red: 0.08, green: 0.04, blue: 0.15)
        case .quant: return Color(red: 0.05, green: 0.04, blue: 0.01)
        case .terminal: return Color.black.opacity(0.6)
        }
    }
    
    private func dynamicTreeHeight(nodeCount: Int) -> CGFloat {
        if nodeCount <= 3 { return 130 }
        if nodeCount <= 7 { return 180 }
        return 230
    }
}

// MARK: - Dedicated Binary Tree Canvas Layout

struct BinaryTreeCanvasView: View {
    let nodes: [Int?]
    let accentColor: Color
    let isLightMode: Bool
    let zone: ZoneType
    var annotations: [String: String]? = nil
    
    // Calculate total levels in the binary tree
    private var totalLevels: Int {
        guard !nodes.isEmpty else { return 1 }
        let count = nodes.count
        var levels = 1
        var capacity = 1
        while capacity < count {
            levels += 1
            capacity = (capacity << 1) | 1
        }
        return min(max(levels, 1), 5)
    }
    
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let nodeDiameter: CGFloat = totalLevels >= 4 ? 28 : (totalLevels == 3 ? 34 : 38)
            let radius = nodeDiameter / 2
            
            let verticalPadding: CGFloat = 20
            let usableHeight = max(60, height - (verticalPadding * 2))
            let levelHeight = usableHeight / CGFloat(max(1, totalLevels - 1))
            
            ZStack {
                // 1. Draw Connecting Branches (Edges)
                Path { path in
                    for i in 0..<nodes.count {
                        guard let _ = nodes[i] else { continue }
                        let parentPoint = nodePosition(index: i, width: width, levelHeight: levelHeight, topPadding: verticalPadding, radius: radius)
                        
                        // Left child (2i + 1)
                        let leftIdx = 2 * i + 1
                        if leftIdx < nodes.count, let _ = nodes[leftIdx] {
                            let leftPoint = nodePosition(index: leftIdx, width: width, levelHeight: levelHeight, topPadding: verticalPadding, radius: radius)
                            path.move(to: parentPoint)
                            path.addLine(to: leftPoint)
                        }
                        
                        // Right child (2i + 2)
                        let rightIdx = 2 * i + 2
                        if rightIdx < nodes.count, let _ = nodes[rightIdx] {
                            let rightPoint = nodePosition(index: rightIdx, width: width, levelHeight: levelHeight, topPadding: verticalPadding, radius: radius)
                            path.move(to: parentPoint)
                            path.addLine(to: rightPoint)
                        }
                    }
                }
                .stroke(
                    LinearGradient(
                        colors: [accentColor.opacity(0.6), accentColor.opacity(0.3)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: zone == .terminal ? 1.5 : 2, lineCap: .round, lineJoin: .round)
                )
                
                // 2. Draw Nodes (Vertices)
                ForEach(0..<nodes.count, id: \.self) { idx in
                    if let value = nodes[idx] {
                        let center = nodePosition(index: idx, width: width, levelHeight: levelHeight, topPadding: verticalPadding, radius: radius)
                        
                        TreeNodePill(
                            value: value,
                            index: idx,
                            diameter: nodeDiameter,
                            accentColor: accentColor,
                            isLightMode: isLightMode,
                            zone: zone,
                            annotation: annotations?[String(idx)] // keys are level-order indices (value lookup double-labelled nodes like 0)
                        )
                        .position(center)
                    }
                }
            }
        }
        .padding(10)
    }
    
    /// Calculate exact center (x, y) for a level-order binary tree node at index
    private func nodePosition(index: Int, width: CGFloat, levelHeight: CGFloat, topPadding: CGFloat, radius: CGFloat) -> CGPoint {
        guard index >= 0 else { return .zero }
        let level = Int(floor(log2(Double(index + 1))))
        let levelStartIdx = (1 << level) - 1
        let posInLevel = index - levelStartIdx
        let totalInLevel = 1 << level
        
        let xStep = width / CGFloat(totalInLevel)
        let x = (CGFloat(posInLevel) + 0.5) * xStep
        let y = totalLevels == 1
            ? (topPadding + levelHeight / 2)
            : (topPadding + CGFloat(level) * levelHeight)
        
        return CGPoint(x: x, y: y)
    }
}

// MARK: - Sleek Node Pill Component

struct TreeNodePill: View {
    let value: Int
    let index: Int
    let diameter: CGFloat
    let accentColor: Color
    let isLightMode: Bool
    let zone: ZoneType
    var annotation: String? = nil
    
    var body: some View {
        ZStack {
            // Node circle background
            Circle()
                .fill(nodeBackground)
                .frame(width: diameter, height: diameter)
                .overlay(
                    Circle()
                        .stroke(accentColor.opacity(0.85), lineWidth: zone == .product ? 2 : 1.5)
                )
                .shadow(color: accentColor.opacity(0.25), radius: 6, x: 0, y: 2)
            
            // Value text
            Text("\(value)")
                .font(.system(size: diameter > 30 ? 13 : 11, weight: .black, design: .monospaced))
                .foregroundColor(nodeTextColor)
                .minimumScaleFactor(0.8)
            
            // Optional root / target annotation badge
            if let annot = annotation, !annot.isEmpty {
                Text(annot)
                    .font(.system(size: 8, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(accentColor)
                    .clipShape(Capsule())
                    .offset(y: -(diameter / 2 + 8))
            }
        }
    }
    
    private var nodeBackground: Color {
        if isLightMode {
            return Color.white.opacity(0.95)
        }
        switch zone {
        case .product: return Color.black
        case .terminal: return Color.black
        case .quant: return Color(red: 0.12, green: 0.09, blue: 0.02)
        case .ai: return Color(red: 0.18, green: 0.08, blue: 0.32)
        default: return Color(white: 0.12)
        }
    }
    
    private var nodeTextColor: Color {
        if isLightMode {
            return Color.black
        }
        switch zone {
        case .terminal: return Color(red: 0.0, green: 1.0, blue: 0.25)
        case .quant: return Color(red: 1.0, green: 0.72, blue: 0.08)
        default: return Color.white
        }
    }
}
