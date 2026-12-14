import SwiftUI

struct HeaderView: View {
    @ObservedObject var gameEngine: GameEngine
    var isLightMode: Bool = false
    var onOpenSettings: () -> Void
    
    private var zone: ZoneType { gameEngine.currentZone }
    
    private var primaryColor: Color {
        zone.primaryColor(isLightMode: isLightMode)
    }
    
    private var textPrimaryColor: Color {
        zone.textPrimaryColor(isLightMode: isLightMode)
    }
    
    @State private var popover: HeaderPopover? = nil
    
    private func binding(_ which: HeaderPopover) -> Binding<Bool> {
        Binding(get: { popover == which }, set: { if !$0 && popover == which { popover = nil } })
    }
    
    private var zonePopover: some View {
        ZonePopoverContent(gameEngine: gameEngine) {
            popover = nil
            // Let the popover dismiss before presenting the settings sheet.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onOpenSettings() }
        }
    }
    
    var body: some View {
        if gameEngine.activeCompanySurge == .anthropic {
            claudeHeader
        } else if gameEngine.activeCompanySurge == .openai {
            openAIHeader
        } else {
            switch zone {
            case .terminal:
                terminalHeader
            default:
                standardHeader
            }
        }
    }
    
    // MARK: - Claude iOS App Liquid Glass Header
    
    private var claudeHeader: some View {
        HStack {
            // Left: Single Integrated Anthropic Surge Liquid Glass Pill Button (Logo + Name)
            Button(action: {
                HapticManager.shared.selection()
                popover = .zone
            }) {
                HStack(spacing: 8) {
                    Image("AnthropicLogo")
                        .resizable()
                        .renderingMode(.template)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 14, height: 14)
                        .foregroundColor(Color(red: 0.85, green: 0.47, blue: 0.34))
                    
                    Text("ANTHROPIC")
                        .font(.system(size: 11, weight: .bold, design: .serif))
                        .foregroundColor(Color(red: 0.85, green: 0.47, blue: 0.34))
                }
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(
                    Capsule()
                        .fill(Color(red: 0.85, green: 0.47, blue: 0.34).opacity(0.18))
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                )
                .overlay(Capsule().stroke(Color(red: 0.85, green: 0.47, blue: 0.34).opacity(0.4), lineWidth: 1))
            }
            .buttonStyle(PlainButtonStyle())
            .popover(isPresented: binding(.zone)) { zonePopover }
            
            Spacer()
            
            // Right: Integrated Heat + Salary Liquid Glass Pill
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    streakLabel(color: .orange)
                    Text(gameEngine.careerChipText)
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                }
                .foregroundColor(Color(red: 0.13, green: 0.85, blue: 0.45))
            }
            .padding(.horizontal, 11)
            .frame(height: 36)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
            .contentShape(Capsule())
            .onTapGesture { HapticManager.shared.selection(); popover = .career }
            .popover(isPresented: binding(.career)) { CareerPopoverContent(gameEngine: gameEngine) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
    
    // MARK: - OpenAI ChatGPT Liquid Glass Header
    
    private var openAIHeader: some View {
        HStack {
            // Left: Single Integrated OpenAI Surge Liquid Glass Pill Button
            Button(action: {
                HapticManager.shared.selection()
                popover = .zone
            }) {
                HStack(spacing: 7) {
                    Image("OpenAILogo")
                        .resizable()
                        .renderingMode(.template)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 14, height: 14)
                        .foregroundColor(.white)
                    
                    Text("OPENAI")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.12))
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                )
                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
            }
            .buttonStyle(PlainButtonStyle())
            .popover(isPresented: binding(.zone)) { zonePopover }
            
            Spacer()
            
            // Right: Integrated Heat + Salary Liquid Glass Pill
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    streakLabel(color: .orange)
                    Text(gameEngine.careerChipText)
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                }
                .foregroundColor(Color(red: 0.13, green: 0.85, blue: 0.45))
            }
            .padding(.horizontal, 11)
            .frame(height: 36)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
            .contentShape(Capsule())
            .onTapGesture { HapticManager.shared.selection(); popover = .career }
            .popover(isPresented: binding(.career)) { CareerPopoverContent(gameEngine: gameEngine) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
    
    // MARK: - Standard Header (Zones 0-4)
    
    private var standardHeader: some View {
        HStack(spacing: 8) {
            // Interactive Zone Badge + Settings Chip Button
            Button(action: {
                HapticManager.shared.selection()
                popover = .zone
            }) {
                zoneBadgeChip
            }
            .buttonStyle(PlainButtonStyle())
            .popover(isPresented: binding(.zone)) { zonePopover }
            
            Spacer()
            
            // SWE Title & Virtual Salary TC
            Button { HapticManager.shared.selection(); popover = .streak } label: { streakBadge }
                .buttonStyle(.plain)
                .popover(isPresented: binding(.streak)) { StreakPopoverContent(gameEngine: gameEngine) }
            
            Button { HapticManager.shared.selection(); popover = .career } label: { salaryBadge }
                .buttonStyle(.plain)
                .popover(isPresented: binding(.career)) { CareerPopoverContent(gameEngine: gameEngine) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
    
    // MARK: - Integrated Zone + Settings Chip Button
    
    @ViewBuilder
    private var zoneBadgeChip: some View {
        if gameEngine.activeCompanySurge != .none {
            surgeBadgeChip
        } else {
            standardBadgeChip
        }
    }
    
    @ViewBuilder
    private var standardBadgeChip: some View {
        let label = zone.title.uppercased()
        
        switch zone {
        case .product:
            // Neubrutalism chip: gear icon + label + micro dots
            HStack(spacing: 5) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 11, weight: .bold))
                Text(label)
                    .font(.system(size: 11, weight: .black))
                zoneProgressDots
            }
            .foregroundColor(isLightMode ? .white : .black)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(isLightMode ? Color.black : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(isLightMode ? Color.black : Color.white, lineWidth: 2)
            )
            
        case .data:
            // Skeuomorphic chip: db icon + label + micro dots
            HStack(spacing: 5) {
                Image(systemName: "cylinder.split.1x2")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(primaryColor)
                
                Text(label)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(primaryColor)
                
                zoneProgressDots
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: isLightMode
                                ? [Color(red: 0.94, green: 0.97, blue: 0.94), Color(red: 0.88, green: 0.93, blue: 0.89)]
                                : [Color(red: 0.08, green: 0.14, blue: 0.08), Color(red: 0.04, green: 0.08, blue: 0.04)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        Capsule()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(isLightMode ? 0.5 : 0.1),
                                        primaryColor.opacity(0.3)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1.5
                            )
                    )
            )
            .shadow(color: Color.black.opacity(isLightMode ? 0.12 : 0.4), radius: 3, x: 0, y: 2)
            
        case .cloud:
            // Liquid Glass capsule chip: cloud icon + label + micro dots
            HStack(spacing: 5) {
                Image(systemName: "cloud.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(primaryColor)
                    .shadow(color: primaryColor.opacity(0.6), radius: 4)
                
                Text(label)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(primaryColor)
                
                zoneProgressDots
            }
            .padding(.horizontal, 11)
            .frame(height: 28)
            .background(
                ZStack {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: isLightMode
                                    ? [Color.white.opacity(0.75), Color.white.opacity(0.5)]
                                    : [Color(red: 0.15, green: 0.25, blue: 0.42).opacity(0.55), Color(red: 0.08, green: 0.14, blue: 0.28).opacity(0.4)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    Capsule()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(isLightMode ? 0.85 : 0.50),
                                    Color(red: 0.4, green: 0.75, blue: 1.0).opacity(isLightMode ? 0.4 : 0.2),
                                    Color.white.opacity(isLightMode ? 0.3 : 0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                }
            )
            .shadow(color: isLightMode ? Color(red: 0.2, green: 0.5, blue: 0.9).opacity(0.12) : Color(red: 0.1, green: 0.4, blue: 0.8).opacity(0.25), radius: 8, y: 3)
            
        case .ai:
            // AI chip: cpu icon + label + micro dots
            HStack(spacing: 5) {
                Image(systemName: "cpu.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.purple)
                
                Text(label)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(.purple)
                
                zoneProgressDots
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                Capsule()
                    .fill(Color.purple.opacity(0.15))
                    .overlay(Capsule().stroke(Color.purple.opacity(0.3), lineWidth: 1))
            )
            
        case .quant:
            // Quant HFT chip: chart icon + label + micro dots
            HStack(spacing: 5) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(red: 1.0, green: 0.72, blue: 0.08))
                
                Text(label)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(Color(red: 1.0, green: 0.72, blue: 0.08))
                
                zoneProgressDots
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                Capsule()
                    .fill(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.1))
                    .overlay(
                        Capsule()
                            .stroke(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(0.25), lineWidth: 1)
                    )
            )
            
        case .terminal:
            EmptyView()
        }
    }
    
    // MARK: - Zone Progression Dots Indicator
    
    @ViewBuilder
    private var zoneProgressDots: some View {
        // Zone mastery: dots fill as you get answers right in your recent window (6 of last 8 to advance).
        let completed = gameEngine.zoneMasteryCorrect
        HStack(spacing: 3) {
            ForEach(0..<ZoneMastery.required, id: \.self) { index in
                let isFilled = index < completed
                switch zone {
                case .product:
                    Rectangle()
                        .fill((isLightMode ? Color.white : Color.black).opacity(isFilled ? 1.0 : 0.28))
                        .frame(width: 4, height: 4)
                case .terminal:
                    Text(isFilled ? "■" : "□")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25).opacity(isFilled ? 1.0 : 0.35))
                case .quant:
                    Rectangle()
                        .fill(Color(red: 1.0, green: 0.72, blue: 0.08).opacity(isFilled ? 1.0 : 0.3))
                        .frame(width: 3, height: 6)
                case .ai:
                    Circle()
                        .fill(Color.purple.opacity(isFilled ? 1.0 : 0.3))
                        .frame(width: 4, height: 4)
                default:
                    Circle()
                        .fill(primaryColor.opacity(isFilled ? 1.0 : 0.3))
                        .frame(width: 4, height: 4)
                }
            }
        }
        .padding(.leading, 2)
    }
    
    @ViewBuilder
    private var surgeBadgeChip: some View {
        let surge = gameEngine.activeCompanySurge
        let label = surge.companyName.uppercased()
        let textColor: Color = surge.badgeTextColor
        
        HStack(spacing: 6) {
            if let logoName = surge.logoImageName {
                Image(logoName)
                    .resizable()
                    .renderingMode(.template)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 14, height: 14)
            } else {
                Image(systemName: surge.badgeIcon)
                    .font(.system(size: 11, weight: .bold))
            }
            Text(label)
                .font(.system(size: 11, weight: .black, design: surge.fontDesign))
        }
        .foregroundColor(textColor)
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background(
            Group {
                if surge.usesFrostedButton {
                    Capsule()
                        .fill(surge.primaryColor.opacity(0.18))
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                } else if #available(iOS 26.0, *) {
                    Capsule()
                        .fill(surge.primaryColor.opacity(0.10))
                        .glassEffect(.regular)
                } else {
                    Capsule()
                        .fill(surge.primaryColor.opacity(0.18))
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                }
            }
        )
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(surge.badgeBorderColor, lineWidth: surge.badgeBorderWidth > 0 ? surge.badgeBorderWidth : 1)
        )
    }
    
    // MARK: - Salary Badge
    
    /// Daily streak (extended by finishing a 10-card session). Dim until today's session is done.
    private func streakLabel(color: Color) -> some View {
        let done = gameEngine.hasPlayedSessionToday
        let progress = done ? 1 : CGFloat(gameEngine.sessionTotal) / CGFloat(SessionRules.length)
        return HStack(spacing: 4) {
            // Flame inside a ring that fills as today's session progresses (outline until done).
            ZStack {
                Circle().stroke(color.opacity(0.25), lineWidth: 2)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: progress)
                Image(systemName: done ? "flame.fill" : "flame")
                    .font(.system(size: 9, weight: .bold))
            }
            .frame(width: 18, height: 18)
            Text("\(gameEngine.streak)")
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .contentTransition(.numericText())
        }
        .foregroundColor(done ? color : color.opacity(0.85))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(gameEngine.streak) day streak\(done ? ", done today" : ", \(gameEngine.sessionTotal) of \(SessionRules.length) cards today")")
    }
    
    private var streakBadge: some View {
        streakLabel(color: .orange)
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(salaryBadgeBackground(color: .orange))
    }
    
    private var salaryBadge: some View {
        let salaryColor: Color = {
            let surge = gameEngine.activeCompanySurge
            if surge != .none {
                return surge.isLightSurge ? .black : .white
            }
            switch zone {
            case .quant: return Color(red: 1.0, green: 0.72, blue: 0.08)
            case .terminal: return Color(red: 0.0, green: 1.0, blue: 0.25)
            default: return isLightMode ? Color(red: 0.08, green: 0.55, blue: 0.28) : Color(red: 0.13, green: 0.85, blue: 0.45)
            }
        }()
        
        return HStack(spacing: 4) {
            Image(systemName: gameEngine.bestOffer == nil ? "graduationcap.fill" : "briefcase.fill")
                .font(.system(size: 10, weight: .bold))
            Text(gameEngine.careerChipText)
                .font(.system(size: 11, weight: .bold))
                .lineLimit(1)
        }
        .foregroundColor(salaryColor)
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background(salaryBadgeBackground(color: salaryColor))
    }
    
    @ViewBuilder
    private func salaryBadgeBackground(color: Color) -> some View {
        switch zone {
        case .product:
            RoundedRectangle(cornerRadius: 3)
                .fill(color.opacity(isLightMode ? 0.12 : 0.1))
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(isLightMode ? Color.black : Color.white, lineWidth: 2))
        default:
            Capsule()
                .fill(color.opacity(isLightMode ? 0.12 : 0.15))
                .background(chipLegibilityBacking)
                .overlay(Capsule().stroke(color.opacity(0.4), lineWidth: 1))
        }
    }
    
    /// Company surge backgrounds are loud gradients (e.g. Google's rainbow); give translucent
    /// chips a dark frosted backing so their text stays readable.
    @ViewBuilder
    private var chipLegibilityBacking: some View {
        if gameEngine.activeCompanySurge != .none {
            Capsule()
                .fill(gameEngine.activeCompanySurge.isLightSurge ? Color.white.opacity(0.7) : Color.black.opacity(0.55))
                .background(.ultraThinMaterial, in: Capsule())
        }
    }
    
    // MARK: - Terminal Header (Zone 5 special layout)
    
    private var terminalHeader: some View {
        HStack(spacing: 8) {
            Button(action: {
                HapticManager.shared.selection()
                popover = .zone
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "terminal.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25))
                    Text("user@gales $")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(Color(red: 0.0, green: 1.0, blue: 0.25))
                    zoneProgressDots
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.6))
                .cornerRadius(4)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(red: 0.0, green: 1.0, blue: 0.25).opacity(0.3), lineWidth: 1))
            }
            .buttonStyle(PlainButtonStyle())
            .popover(isPresented: binding(.zone)) { zonePopover }
            
            Spacer()
            
            Button { HapticManager.shared.selection(); popover = .streak } label: {
                Text("streak:\(gameEngine.streak) \(gameEngine.sessionTotal)/\(SessionRules.length)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.orange.opacity(0.85))
            }
            .buttonStyle(.plain)
            .popover(isPresented: binding(.streak)) { StreakPopoverContent(gameEngine: gameEngine) }
            
            Button { HapticManager.shared.selection(); popover = .career } label: {
                Text(gameEngine.careerChipText)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .lineLimit(1)
                    .foregroundColor(Color(red: 0.0, green: 0.8, blue: 0.2).opacity(0.85))
            }
            .buttonStyle(.plain)
            .popover(isPresented: binding(.career)) { CareerPopoverContent(gameEngine: gameEngine) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }
}
