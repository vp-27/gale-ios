import SwiftUI

struct ZoneBackgroundView: View {
    let zone: ZoneType
    let companySurge: CompanySurge
    var isLightMode: Bool = false
    
    var body: some View {
        ZStack {
            if companySurge != .none {
                surgeBackground
            } else {
                // Zone Base Gradient
                zone.backgroundGradient(isLightMode: isLightMode)
                    .ignoresSafeArea()
                
                // Zone-specific animated background layer
                switch zone {
                case .product:
                    neubrutalistDecorations
                case .data:
                    skeuomorphicTexture
                case .cloud:
                    CloudFogAnimation(isLightMode: isLightMode)
                        .ignoresSafeArea()
                case .ai:
                    NeuralNetworkAnimation()
                        .ignoresSafeArea()
                case .quant:
                    HFTGridAnimation()
                        .ignoresSafeArea()
                case .terminal:
                    TerminalOverlay()
                        .ignoresSafeArea()
                }
            }
        }
    }
    
    @ViewBuilder
    private var surgeBackground: some View {
        let isLightSurge = companySurge.isLightSurge
        
        // Base gradient from company theme
        LinearGradient(
            colors: companySurge.gradientColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        
        // Company-specific animated overlay
        switch companySurge {
        case .meta:
            // Meta AI / Threads multi-color spectrum infinity ring mesh
            MetaSurgeAnimation()
                .ignoresSafeArea()
        case .amazon:
            // Amazon package box silhouettes & AWS cloud stream
            AmazonSurgeAnimation()
                .ignoresSafeArea()
        case .robinhood:
            // Live real-time stock area chart with pulsing market dot
            RobinhoodSurgeAnimation()
                .ignoresSafeArea()
        case .microsoft:
            // Windows 11 Fluent 4-tile acrylic shimmer
            MicrosoftSurgeAnimation()
                .ignoresSafeArea()
        case .cloudflare:
            // Cyber security edge PoP network & DDoS radar sweep
            CloudflareSurgeAnimation()
                .ignoresSafeArea()
        case .snowflake:
            // 6-fold crystal snowflake rotation & ice shimmer
            SnowflakeSurgeAnimation()
                .ignoresSafeArea()
        case .databricks:
            // Stacked isometric data lake layers & spark pipelines
            DatabricksSurgeAnimation()
                .ignoresSafeArea()
        case .scale:
            // Synthetic data ML bounding-box scanner grid
            ScaleSurgeAnimation()
                .ignoresSafeArea()
        case .blackrock:
            // Aladdin institutional portfolio risk radar matrix
            BlackRockSurgeAnimation()
                .ignoresSafeArea()
        case .airbnb:
            // Rausch pink sunset horizon wave & location pulses
            AirbnbSurgeAnimation()
                .ignoresSafeArea()
        case .google:
            // 4-color dot matrix
            GoogleSurgeAnimation()
                .ignoresSafeArea()
        case .apple:
            // Cinematic minimal — radial glow
            RadialGradient(
                colors: [Color.white.opacity(0.06), Color.clear],
                center: .center,
                startRadius: 50,
                endRadius: 400
            )
            .ignoresSafeArea()
        case .stripe:
            // Payment flow lines
            StripeSurgeAnimation()
                .ignoresSafeArea()
        case .netflix:
            // Film reel horizontal scan lines
            NetflixSurgeAnimation()
                .ignoresSafeArea()
        case .spotify:
            // Pulsing equalizer bars
            SpotifySurgeAnimation()
                .ignoresSafeArea()
        case .openai:
            // ChatGPT-style teal neural circuit
            OpenAISurgeAnimation()
                .ignoresSafeArea()
        case .anthropic:
            // Claude warm organic texture
            AnthropicSurgeAnimation()
                .ignoresSafeArea()
        case .bloomberg, .citadel, .janeStreet:
            // Terminal/quant overlays reused with company coloring
            TerminalOverlay()
                .ignoresSafeArea()
        default:
            EmptyView()
        }
        
        // Global vignette for depth
        RadialGradient(
            colors: [Color.clear, Color.black.opacity(isLightSurge ? 0.15 : 0.55)],
            center: .center,
            startRadius: 150,
            endRadius: 700
        )
        .ignoresSafeArea()
    }
    
    // MARK: - Zone 0: Neubrutalism Geometric Decorations
    
    private var neubrutalistDecorations: some View {
        GeometryReader { geo in
            let strokeColor = isLightMode ? Color.black.opacity(0.05) : Color.white.opacity(0.04)
            
            // Rotated square top-right
            Rectangle()
                .stroke(strokeColor, lineWidth: 2.5)
                .frame(width: 100, height: 100)
                .rotationEffect(.degrees(12))
                .position(x: geo.size.width * 0.88, y: geo.size.height * 0.08)
            
            // Small circle bottom-left
            Circle()
                .stroke(strokeColor, lineWidth: 2)
                .frame(width: 60, height: 60)
                .position(x: geo.size.width * 0.08, y: geo.size.height * 0.75)
            
            // Triangle shape mid-right
            Rectangle()
                .stroke(strokeColor, lineWidth: 2)
                .frame(width: 45, height: 45)
                .rotationEffect(.degrees(45))
                .position(x: geo.size.width * 0.92, y: geo.size.height * 0.55)
            
            // Dots pattern top-left
            ForEach(0..<3, id: \.self) { row in
                ForEach(0..<3, id: \.self) { col in
                    Circle()
                        .fill(strokeColor)
                        .frame(width: 4, height: 4)
                        .position(
                            x: geo.size.width * 0.06 + CGFloat(col) * 12,
                            y: geo.size.height * 0.12 + CGFloat(row) * 12
                        )
                }
            }
        }
        .ignoresSafeArea()
    }
    
    // MARK: - Zone 1: Skeuomorphic Brushed Texture
    
    private var skeuomorphicTexture: some View {
        ZStack {
            // Subtle brushed metal gradient overlay
            LinearGradient(
                colors: [
                    Color.white.opacity(isLightMode ? 0.3 : 0.02),
                    Color.clear,
                    Color.black.opacity(isLightMode ? 0.05 : 0.1),
                    Color.clear,
                    Color.white.opacity(isLightMode ? 0.15 : 0.01)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Green ambient glow
            RadialGradient(
                colors: [
                    Color(red: 0.04, green: 0.90, blue: 0.45).opacity(isLightMode ? 0.08 : 0.12),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 10,
                endRadius: 300
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Zone 2: Cloud Fog Animation

// MARK: - Zone 2: Atmospheric Floating Fog Animation

struct CloudFogAnimation: View {
    var isLightMode: Bool = false
    
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                
                // Floating Soft Ambient Fog Patches
                let fogPatches: [(speedX: Double, speedY: Double, phase: Double, yRatio: Double, scale: Double)] = [
                    (0.015, 0.008, 0.0, 0.18, 1.3),
                    (0.010, 0.006, 2.5, 0.42, 1.6),
                    (0.018, 0.010, 4.2, 0.68, 1.4),
                    (0.012, 0.007, 1.8, 0.85, 1.5),
                    (0.022, 0.012, 3.1, 0.32, 1.1),
                    (0.016, 0.009, 5.5, 0.58, 1.2)
                ]
                
                for (i, p) in fogPatches.enumerated() {
                    let fi = Double(i)
                    let totalW = size.width * 1.8
                    let rawX = fmod(time * p.speedX * 60.0 + p.phase * 120.0, totalW)
                    let x = CGFloat(rawX) - size.width * 0.4
                    let y = size.height * (p.yRatio + 0.04 * sin(time * p.speedY * 40.0 + p.phase))
                    
                    let radius = size.width * 0.5 * p.scale
                    let center = CGPoint(x: x, y: y)
                    
                    let alpha = isLightMode ? 0.22 : 0.08
                    let pulse = 0.02 * sin(time * 0.15 + fi)
                    let fogColor = isLightMode
                        ? Color.white.opacity(alpha + pulse)
                        : Color(red: 0.40, green: 0.60, blue: 0.90).opacity(alpha + pulse)
                    
                    let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [
                                fogColor,
                                fogColor.opacity(0.6),
                                fogColor.opacity(0.2),
                                .clear
                            ]),
                            center: center,
                            startRadius: 0,
                            endRadius: radius
                        )
                    )
                }
                
                // Subtle Glistening Vapor Particles
                let particleCount = 20
                for i in 0..<particleCount {
                    let fi = Double(i)
                    let pSpeed = 0.01 + 0.008 * sin(fi * 2.7)
                    let pXSpan = Double(size.width) * 1.2
                    let pYSpan = Double(size.height) * 1.2
                    
                    let pRawX = fmod(time * pSpeed * 80.0 + fi * 83.0, pXSpan)
                    let pRawY = fmod(time * (pSpeed * 0.5) * 80.0 + fi * 117.0, pYSpan)
                    
                    let px = CGFloat(pRawX) - size.width * 0.1
                    let py = size.height * 1.1 - CGFloat(pRawY)
                    
                    let pRadius = CGFloat(2.0 + 2.5 * abs(sin(fi * 5.3)))
                    let pPulse = 0.2 + 0.3 * sin(time * 1.2 + fi * 2.5)
                    
                    let particleColor = isLightMode
                        ? Color.white.opacity(0.35 * pPulse)
                        : Color(red: 0.6, green: 0.8, blue: 1.0).opacity(0.3 * pPulse)
                    
                    let pRect = CGRect(x: px - pRadius, y: py - pRadius, width: pRadius * 2, height: pRadius * 2)
                    context.fill(
                        Path(ellipseIn: pRect),
                        with: .radialGradient(
                            Gradient(colors: [particleColor, .clear]),
                            center: CGPoint(x: px, y: py),
                            startRadius: 0,
                            endRadius: pRadius
                        )
                    )
                }
            }
        }
    }
}

// MARK: - Zone 3: Neural Network Pulse Animation

struct NeuralNetworkAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                
                // Floating neural nodes
                let nodeCount = 12
                var nodes: [CGPoint] = []
                
                for i in 0..<nodeCount {
                    let fi = Double(i)
                    let x = size.width * (0.1 + 0.8 * ((sin(fi * 1.7 + time * 0.04) + 1) / 2))
                    let y = size.height * (0.1 + 0.8 * ((cos(fi * 2.3 + time * 0.03) + 1) / 2))
                    nodes.append(CGPoint(x: x, y: y))
                    
                    let pulseOpacity = 0.15 + 0.1 * sin(time * 0.8 + fi * 0.5)
                    let nodeRadius: CGFloat = 3 + 2 * sin(time * 0.6 + fi)
                    
                    let glowRect = CGRect(x: x - 20, y: y - 20, width: 40, height: 40)
                    context.fill(
                        Path(ellipseIn: glowRect),
                        with: .radialGradient(
                            Gradient(colors: [Color.purple.opacity(pulseOpacity), Color.clear]),
                            center: CGPoint(x: x, y: y),
                            startRadius: 0,
                            endRadius: 20
                        )
                    )
                    
                    let dotRect = CGRect(
                        x: x - nodeRadius / 2, y: y - nodeRadius / 2,
                        width: nodeRadius, height: nodeRadius
                    )
                    context.fill(
                        Path(ellipseIn: dotRect),
                        with: .color(Color.purple.opacity(0.4 + 0.2 * sin(time + fi)))
                    )
                }
                
                for i in 0..<nodes.count {
                    for j in (i+1)..<nodes.count {
                        let dist = hypot(nodes[i].x - nodes[j].x, nodes[i].y - nodes[j].y)
                        if dist < 180 {
                            let opacity = (1 - dist / 180) * 0.08
                            var path = Path()
                            path.move(to: nodes[i])
                            path.addLine(to: nodes[j])
                            context.stroke(path, with: .color(Color.purple.opacity(opacity)), lineWidth: 0.5)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Zone 4: HFT Grid + Scrolling Stock Tickers

struct HFTGridAnimation: View {
    private let tickers: [(symbol: String, basePrice: Double)] = [
        ("AAPL", 234.56), ("MSFT", 412.89), ("GOOG", 178.23),
        ("AMZN", 198.45), ("NVDA", 145.67), ("META", 523.12),
        ("TSLA", 267.89), ("JPM", 198.34), ("GS", 487.23),
        ("NFLX", 689.12), ("CRM", 312.45), ("BABA", 102.78)
    ]
    
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let amber = Color(red: 1.0, green: 0.72, blue: 0.08)
                
                // Faint grid lines
                let gridSpacing: CGFloat = 50
                for x in stride(from: CGFloat(0), through: size.width, by: gridSpacing) {
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(path, with: .color(amber.opacity(0.04)), lineWidth: 0.5)
                }
                for y in stride(from: CGFloat(0), through: size.height, by: gridSpacing) {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(amber.opacity(0.04)), lineWidth: 0.5)
                }
                
                // Candlestick silhouettes
                let candleCount = 10
                for i in 0..<candleCount {
                    let fi = Double(i)
                    let x = (size.width / CGFloat(candleCount + 1)) * CGFloat(i + 1)
                    let baseY = size.height * 0.6
                    let bodyHeight = 15.0 + 20.0 * abs(sin(time * 0.2 + fi * 0.9))
                    let wickHeight = bodyHeight + 8
                    let isGreen = sin(time * 0.15 + fi * 1.1) > 0
                    let candleColor = isGreen ? Color.green.opacity(0.04) : Color.red.opacity(0.04)
                    
                    var wick = Path()
                    wick.move(to: CGPoint(x: x, y: baseY - wickHeight / 2))
                    wick.addLine(to: CGPoint(x: x, y: baseY + wickHeight / 2))
                    context.stroke(wick, with: .color(candleColor), lineWidth: 1)
                    
                    let bodyRect = CGRect(x: x - 4, y: baseY - bodyHeight / 2, width: 8, height: bodyHeight)
                    context.fill(Path(bodyRect), with: .color(candleColor))
                }
                
                // Scrolling price ticker line at bottom
                let tickerY = size.height * 0.92
                var tickerPath = Path()
                for px in stride(from: CGFloat(0), through: size.width, by: 2) {
                    let noise = sin(Double(px) * 0.05 + time * 1.5) * 3
                    let pt = CGPoint(x: px, y: tickerY + noise)
                    if px == 0 { tickerPath.move(to: pt) }
                    else { tickerPath.addLine(to: pt) }
                }
                context.stroke(tickerPath, with: .color(amber.opacity(0.08)), lineWidth: 1)
                
                // ── Scrolling stock tickers (top row) ──
                let tickerSpacing: CGFloat = 150
                let totalWidth = tickerSpacing * CGFloat(tickers.count)
                let scroll1 = CGFloat(fmod(time * 28, Double(totalWidth)))
                
                for (i, t) in tickers.enumerated() {
                    var x = CGFloat(i) * tickerSpacing - scroll1
                    if x < -tickerSpacing { x += totalWidth }
                    guard x < size.width + tickerSpacing else { continue }
                    
                    let isUp = sin(time * 0.25 + Double(i) * 1.7) > 0
                    let change = abs(sin(time * 0.08 + Double(i) * 2.3)) * 4.5
                    let arrow = isUp ? "▲" : "▼"
                    let changeStr = String(format: "%.1f", change)
                    
                    let text = Text("\(t.symbol) \(arrow)\(changeStr)%")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(isUp ? Color.green.opacity(0.18) : Color.red.opacity(0.18))
                    context.draw(text, at: CGPoint(x: x + 40, y: 50))
                }
                
                // ── Scrolling prices (bottom row, slower, opposite direction) ──
                let scroll2 = CGFloat(fmod(time * 18, Double(totalWidth)))
                
                for (i, t) in tickers.enumerated() {
                    var x = CGFloat(i) * tickerSpacing - scroll2
                    if x < -tickerSpacing { x += totalWidth }
                    guard x < size.width + tickerSpacing else { continue }
                    
                    let priceNoise = sin(time * 0.15 + Double(i) * 1.2) * 8
                    let price = t.basePrice + priceNoise
                    
                    let text = Text("\(t.symbol) $\(String(format: "%.2f", price))")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundColor(amber.opacity(0.10))
                    context.draw(text, at: CGPoint(x: x + 40, y: size.height - 60))
                }
            }
        }
    }
}

// MARK: - Zone 5: Terminal Scanline + CRT Overlay

struct TerminalOverlay: View {
    var body: some View {
        ZStack {
            // Scanlines
            Canvas { context, size in
                for y in stride(from: CGFloat(0), through: size.height, by: 3) {
                    var path = Path()
                    path.addRect(CGRect(x: 0, y: y, width: size.width, height: 1))
                    context.fill(path, with: .color(Color.black.opacity(0.12)))
                }
            }
            .allowsHitTesting(false)
            
            // CRT vignette
            RadialGradient(
                colors: [Color.clear, Color.black.opacity(0.5)],
                center: .center,
                startRadius: 150,
                endRadius: 500
            )
            .allowsHitTesting(false)
            
            // Faint phosphor glow at center
            RadialGradient(
                colors: [
                    Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.03),
                    Color.clear
                ],
                center: .center,
                startRadius: 0,
                endRadius: 300
            )
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Meta Surge: Multi-Color Spectrum Infinity Mesh

struct MetaSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 25.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let metaColors: [Color] = [
                    Color(red: 0.0, green: 0.5, blue: 1.0),   // Meta Blue
                    Color(red: 0.63, green: 0.20, blue: 1.0), // Threads Purple
                    Color(red: 1.0, green: 0.20, blue: 0.40), // Instagram Pink
                    Color(red: 0.0, green: 0.85, blue: 1.0)   // Cyan Glow
                ]
                
                let nodeCount = 14
                var pts: [CGPoint] = []
                
                for i in 0..<nodeCount {
                    let fi = Double(i)
                    let t = time * 0.25 + fi * (Double.pi * 2.0 / Double(nodeCount))
                    let a = size.width * 0.32
                    let denom = 1 + sin(t) * sin(t)
                    let x = size.width * 0.5 + a * cos(t) / denom
                    let y = size.height * 0.45 + a * sin(t) * cos(t) / (denom * 1.8)
                    let pt = CGPoint(x: x, y: y)
                    pts.append(pt)
                    
                    let col = metaColors[i % metaColors.count]
                    let rad: CGFloat = 16 + 10 * sin(time * 0.6 + fi)
                    let glowRect = CGRect(x: x - rad, y: y - rad, width: rad * 2, height: rad * 2)
                    context.fill(
                        Path(ellipseIn: glowRect),
                        with: .radialGradient(
                            Gradient(colors: [col.opacity(0.18), .clear]),
                            center: pt,
                            startRadius: 0,
                            endRadius: rad
                        )
                    )
                }
                
                for i in 0..<pts.count {
                    let next = (i + 1) % pts.count
                    var p = Path()
                    p.move(to: pts[i])
                    p.addLine(to: pts[next])
                    let c1 = metaColors[i % metaColors.count]
                    let c2 = metaColors[next % metaColors.count]
                    context.stroke(
                        p,
                        with: .linearGradient(
                            Gradient(colors: [c1.opacity(0.25), c2.opacity(0.25)]),
                            startPoint: pts[i],
                            endPoint: pts[next]
                        ),
                        lineWidth: 1.5
                    )
                }
            }
        }
    }
}

// MARK: - Amazon Surge: Package Box Silhouettes & AWS Edge Cloud Streams

struct AmazonSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let primeOrange = Color(red: 1.0, green: 0.60, blue: 0.0)
                let awsCyan = Color(red: 0.0, green: 0.64, blue: 0.89)
                
                // Floating Package Tape Lines (vertical speed stream)
                for i in 0..<6 {
                    let fi = Double(i)
                    let progress = fmod(time * 0.06 + fi * 0.18, 1.2) - 0.1
                    let x = size.width * (0.15 + fi * 0.14)
                    let startY = size.height * progress
                    let endY = startY + 80
                    
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: startY))
                    path.addLine(to: CGPoint(x: x, y: endY))
                    context.stroke(path, with: .color(awsCyan.opacity(0.06)), lineWidth: 1.0)
                    
                    // Amazon Box Silhouette
                    let boxY = size.height * fmod(time * 0.03 + fi * 0.22, 1.1) - 20
                    let boxRect = CGRect(x: x - 15, y: boxY, width: 30, height: 22)
                    context.stroke(
                        Path(roundedRect: boxRect, cornerRadius: 3),
                        with: .color(primeOrange.opacity(0.08)),
                        lineWidth: 1.0
                    )
                }
            }
        }
    }
}

// MARK: - Robinhood Surge: Real-Time Stock/Crypto Chart & 24/7 Market Pulse

struct RobinhoodSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 25.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let neonGreen = Color(red: 0.0, green: 1.0, blue: 0.53)
                
                // Undulating Live Stock Area Chart Curve
                var chartPath = Path()
                var areaPath = Path()
                
                let pointsCount = 40
                let stepX = size.width / CGFloat(pointsCount - 1)
                let baseY = size.height * 0.52
                
                areaPath.move(to: CGPoint(x: 0, y: size.height))
                
                for i in 0..<pointsCount {
                    let fi = Double(i)
                    let x = CGFloat(i) * stepX
                    let wave1 = sin(fi * 0.25 + time * 0.8) * 35.0
                    let wave2 = cos(fi * 0.45 - time * 0.5) * 18.0
                    let y = baseY + wave1 + wave2
                    
                    let pt = CGPoint(x: x, y: y)
                    if i == 0 {
                        chartPath.move(to: pt)
                        areaPath.addLine(to: pt)
                    } else {
                        chartPath.addLine(to: pt)
                        areaPath.addLine(to: pt)
                    }
                }
                
                areaPath.addLine(to: CGPoint(x: size.width, y: size.height))
                areaPath.closeSubpath()
                
                // Gradient Fill Under Chart
                context.fill(
                    areaPath,
                    with: .linearGradient(
                        Gradient(colors: [neonGreen.opacity(0.07), neonGreen.opacity(0.01), .clear]),
                        startPoint: CGPoint(x: size.width / 2, y: size.height * 0.4),
                        endPoint: CGPoint(x: size.width / 2, y: size.height)
                    )
                )
                
                // Glowing Line
                context.stroke(chartPath, with: .color(neonGreen.opacity(0.35)), lineWidth: 2.0)
            }
        }
    }
}

// MARK: - Microsoft Surge: Windows 11 Fluent 4-Tile Shimmer

struct MicrosoftSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let msColors: [Color] = [
                    Color(red: 0.95, green: 0.31, blue: 0.13), // Red/Orange
                    Color(red: 0.50, green: 0.73, blue: 0.0),  // Green
                    Color(red: 0.0, green: 0.47, blue: 0.83),  // Blue
                    Color(red: 1.0, green: 0.73, blue: 0.0)   // Yellow
                ]
                
                let tileW: CGFloat = 36
                let tileH: CGFloat = 36
                let gap: CGFloat = 6
                
                let centerX = size.width * 0.82
                let centerY = size.height * 0.18 + sin(time * 0.4) * 8
                
                for r in 0..<2 {
                    for c in 0..<2 {
                        let idx = r * 2 + c
                        let col = msColors[idx]
                        let x = centerX + CGFloat(c) * (tileW + gap) - tileW - gap / 2
                        let y = centerY + CGFloat(r) * (tileH + gap) - tileH - gap / 2
                        
                        let rect = CGRect(x: x, y: y, width: tileW, height: tileH)
                        let pulse = 0.06 + 0.04 * sin(time * 0.8 + Double(idx))
                        
                        context.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(col.opacity(pulse)))
                    }
                }
            }
        }
    }
}

// MARK: - Cloudflare Surge: Edge PoP Network & Security Radar Sweep

struct CloudflareSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let cfOrange = Color(red: 0.95, green: 0.50, blue: 0.13)
                
                // PoP Edge Nodes
                let nodePositions: [CGPoint] = [
                    CGPoint(x: size.width * 0.2, y: size.height * 0.25),
                    CGPoint(x: size.width * 0.8, y: size.height * 0.2),
                    CGPoint(x: size.width * 0.85, y: size.height * 0.75),
                    CGPoint(x: size.width * 0.15, y: size.height * 0.8)
                ]
                
                for (i, pt) in nodePositions.enumerated() {
                    let fi = Double(i)
                    let rad: CGFloat = 6 + 3 * sin(time * 1.2 + fi)
                    let glow = CGRect(x: pt.x - 14, y: pt.y - 14, width: 28, height: 28)
                    context.fill(
                        Path(ellipseIn: glow),
                        with: .radialGradient(
                            Gradient(colors: [cfOrange.opacity(0.15), .clear]),
                            center: pt, startRadius: 0, endRadius: 14
                        )
                    )
                    
                    let dot = CGRect(x: pt.x - rad / 2, y: pt.y - rad / 2, width: rad, height: rad)
                    context.fill(Path(ellipseIn: dot), with: .color(cfOrange.opacity(0.3)))
                }
            }
        }
    }
}

// MARK: - Snowflake Surge: 6-Fold Crystal Snowflake Rotation & Ice Shimmer

struct SnowflakeSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let snowBlue = Color(red: 0.16, green: 0.71, blue: 0.91)
                
                // Rotating Snowflake Flakes
                for i in 0..<8 {
                    let fi = Double(i)
                    let x = size.width * (0.15 + 0.7 * fmod(fi * 0.35 + time * 0.015, 1.0))
                    let y = size.height * fmod(time * 0.02 + fi * 0.14, 1.1) - 20
                    let radius: CGFloat = 8 + 5 * sin(fi * 1.7)
                    
                    let rRect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(
                        Path(ellipseIn: rRect),
                        with: .radialGradient(
                            Gradient(colors: [snowBlue.opacity(0.12), .clear]),
                            center: CGPoint(x: x, y: y), startRadius: 0, endRadius: radius
                        )
                    )
                }
            }
        }
    }
}

// MARK: - Databricks Surge: Stacked Data Lake Delta Layers & Spark Flow

struct DatabricksSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let dbRed = Color(red: 1.0, green: 0.21, blue: 0.13)
                
                // Isometric Delta Layers
                for i in 0..<4 {
                    let fi = Double(i)
                    let y = size.height * (0.2 + fi * 0.18) + sin(time * 0.4 + fi) * 6
                    let w = size.width * 0.7
                    let h: CGFloat = 16
                    let x = (size.width - w) / 2
                    
                    let layerRect = CGRect(x: x, y: y, width: w, height: h)
                    let opac = 0.05 + 0.03 * sin(time * 0.6 + fi * 0.8)
                    context.stroke(
                        Path(roundedRect: layerRect, cornerRadius: 4),
                        with: .color(dbRed.opacity(opac)),
                        lineWidth: 1.0
                    )
                }
            }
        }
    }
}

// MARK: - Scale AI Surge: Synthetic Data Bounding-Box Grid

struct ScaleSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let scalePurple = Color(red: 0.44, green: 0.07, blue: 0.91)
                
                // Scanning Bounding Box
                let progress = fmod(time * 0.08, 1.2) - 0.1
                let boxW: CGFloat = 140
                let boxH: CGFloat = 90
                let x = size.width * 0.5 - boxW / 2
                let y = size.height * progress
                
                let bRect = CGRect(x: x, y: y, width: boxW, height: boxH)
                context.stroke(
                    Path(roundedRect: bRect, cornerRadius: 4),
                    with: .color(scalePurple.opacity(0.12)),
                    lineWidth: 1.0
                )
            }
        }
    }
}

// MARK: - BlackRock Surge: Aladdin Risk Matrix Overlay

struct BlackRockSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let gold = Color(red: 0.83, green: 0.69, blue: 0.22)
                
                // Grid Radar Lines
                let stepY: CGFloat = 60
                for y in stride(from: CGFloat(0), through: size.height, by: stepY) {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(gold.opacity(0.03)), lineWidth: 0.5)
                }
            }
        }
    }
}

// MARK: - Airbnb Surge: Rausch Pink Horizon Sunset Glow

struct AirbnbSurgeAnimation: View {
    var body: some View {
        ZStack {
            RadialGradient(
                colors: [
                    Color(red: 1.0, green: 0.35, blue: 0.37).opacity(0.10),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 10,
                endRadius: 450
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Google Surge: 4-Color Dot Matrix

struct GoogleSurgeAnimation: View {
    private let googleColors: [Color] = [
        Color(red: 0.26, green: 0.52, blue: 0.96),
        Color(red: 0.92, green: 0.26, blue: 0.21),
        Color(red: 0.98, green: 0.73, blue: 0.02),
        Color(red: 0.20, green: 0.66, blue: 0.33)
    ]
    
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                
                for i in 0..<20 {
                    let fi = Double(i)
                    let color = googleColors[i % 4]
                    
                    let x = size.width * fmod(fi * 0.18 + time * 0.008, 1.1)
                    let y = size.height * (0.1 + 0.8 * ((sin(fi * 2.1 + time * 0.05) + 1) / 2))
                    let radius = CGFloat(3 + 2 * sin(time * 0.4 + fi * 0.7))
                    let opacity = 0.08 + 0.06 * sin(time * 0.6 + fi)
                    
                    let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(color.opacity(opacity)))
                }
            }
        }
    }
}

// MARK: - Stripe Surge: Diagonal Payment Flow Lines

struct StripeSurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let stripeIndigo = Color(red: 0.39, green: 0.35, blue: 0.96)
                let stripeCyan = Color(red: 0.0, green: 0.82, blue: 1.0)
                
                let lineCount = 12
                for i in 0..<lineCount {
                    let fi = Double(i)
                    let progress = fmod(time * 0.02 + fi * 0.12, 1.4) - 0.2
                    let startX = size.width * progress
                    let startY: CGFloat = -20
                    let endX = startX + size.width * 0.3
                    let endY = size.height + 20
                    
                    var path = Path()
                    path.move(to: CGPoint(x: startX, y: startY))
                    path.addLine(to: CGPoint(x: endX, y: endY))
                    
                    let opacity = 0.03 + 0.02 * sin(time * 0.5 + fi * 0.8)
                    let color = i % 2 == 0 ? stripeIndigo : stripeCyan
                    context.stroke(path, with: .color(color.opacity(opacity)), lineWidth: 1.5)
                }
            }
        }
    }
}

// MARK: - Netflix Surge: Cinema Scan Lines

struct NetflixSurgeAnimation: View {
    var body: some View {
        Canvas { context, size in
            let netflixRed = Color(red: 0.90, green: 0.04, blue: 0.08)
            
            // Horizontal film-reel lines
            for y in stride(from: CGFloat(0), through: size.height, by: 4) {
                var path = Path()
                path.addRect(CGRect(x: 0, y: y, width: size.width, height: 1))
                context.fill(path, with: .color(Color.black.opacity(0.15)))
            }
            
            // Red glow at top and bottom (cinema letterbox)
            let topRect = CGRect(x: 0, y: 0, width: size.width, height: 60)
            context.fill(
                Path(topRect),
                with: .linearGradient(
                    Gradient(colors: [netflixRed.opacity(0.12), .clear]),
                    startPoint: CGPoint(x: size.width / 2, y: 0),
                    endPoint: CGPoint(x: size.width / 2, y: 60)
                )
            )
            
            let bottomRect = CGRect(x: 0, y: size.height - 60, width: size.width, height: 60)
            context.fill(
                Path(bottomRect),
                with: .linearGradient(
                    Gradient(colors: [.clear, netflixRed.opacity(0.12)]),
                    startPoint: CGPoint(x: size.width / 2, y: size.height - 60),
                    endPoint: CGPoint(x: size.width / 2, y: size.height)
                )
            )
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Spotify Surge: Pulsing Equalizer Bars

struct SpotifySurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let green = Color(red: 0.11, green: 0.84, blue: 0.38)
                
                let barCount = 24
                let barWidth = size.width / CGFloat(barCount + 2)
                let maxHeight = size.height * 0.25
                
                for i in 0..<barCount {
                    let fi = Double(i)
                    let height = maxHeight * (0.3 + 0.7 * abs(sin(time * (0.8 + fi * 0.15) + fi * 0.5)))
                    let x = barWidth * CGFloat(i + 1)
                    let y = size.height - height - 20
                    
                    let opacity = 0.04 + 0.03 * sin(time * 0.4 + fi * 0.3)
                    let barRect = CGRect(x: x, y: y, width: barWidth * 0.6, height: height)
                    context.fill(
                        Path(roundedRect: barRect, cornerRadius: 2),
                        with: .color(green.opacity(opacity))
                    )
                }
            }
        }
    }
}

// MARK: - OpenAI Surge: ChatGPT-Style Teal Circuit

struct OpenAISurgeAnimation: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let teal = Color(red: 0.06, green: 0.65, blue: 0.54)
                
                // Floating circuit nodes
                let nodeCount = 10
                var nodes: [CGPoint] = []
                
                for i in 0..<nodeCount {
                    let fi = Double(i)
                    let x = size.width * (0.1 + 0.8 * ((sin(fi * 1.4 + time * 0.03) + 1) / 2))
                    let y = size.height * (0.1 + 0.8 * ((cos(fi * 1.9 + time * 0.025) + 1) / 2))
                    nodes.append(CGPoint(x: x, y: y))
                    
                    let pulseOpacity = 0.10 + 0.08 * sin(time * 0.6 + fi * 0.5)
                    let nodeRadius: CGFloat = 3 + 2 * sin(time * 0.4 + fi)
                    
                    let glowRect = CGRect(x: x - 18, y: y - 18, width: 36, height: 36)
                    context.fill(
                        Path(ellipseIn: glowRect),
                        with: .radialGradient(
                            Gradient(colors: [teal.opacity(pulseOpacity), .clear]),
                            center: CGPoint(x: x, y: y),
                            startRadius: 0,
                            endRadius: 18
                        )
                    )
                    
                    let dotRect = CGRect(x: x - nodeRadius / 2, y: y - nodeRadius / 2, width: nodeRadius, height: nodeRadius)
                    context.fill(Path(ellipseIn: dotRect), with: .color(teal.opacity(0.3 + 0.2 * sin(time + fi))))
                }
                
                // Connections
                for i in 0..<nodes.count {
                    for j in (i+1)..<nodes.count {
                        let dist = hypot(nodes[i].x - nodes[j].x, nodes[i].y - nodes[j].y)
                        if dist < 160 {
                            let opacity = (1 - dist / 160) * 0.06
                            var path = Path()
                            path.move(to: nodes[i])
                            path.addLine(to: nodes[j])
                            context.stroke(path, with: .color(teal.opacity(opacity)), lineWidth: 0.5)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Anthropic Surge: Claude iOS App Theme (Terracotta Ambient Glow)

struct AnthropicSurgeAnimation: View {
    var body: some View {
        ZStack {
            Color(red: 0.09, green: 0.09, blue: 0.10)
                .ignoresSafeArea()
            
            // Soft terracotta ambient glow matching Claude logo
            RadialGradient(
                colors: [
                    Color(red: 0.85, green: 0.47, blue: 0.34).opacity(0.12),
                    Color.clear
                ],
                center: .top,
                startRadius: 10,
                endRadius: 550
            )
            .ignoresSafeArea()
        }
    }
}
