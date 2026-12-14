import SwiftUI

struct SettingsView: View {
    @ObservedObject var gameEngine: GameEngine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemColorScheme
    
    @State private var apiKey: String = GeminiKeyStore.apiKey
    @AppStorage("theme_preference") private var themePreference: String = "auto"
    @State private var showResetConfirmation: Bool = false
    
    private var isLightMode: Bool {
        if themePreference == "light" { return true }
        if themePreference == "dark" { return false }
        return systemColorScheme == .light
    }
    
    private var unexploredList: [PatternStat] {
        gameEngine.patternStats.filter { $0.isUnexplored }
    }
    
    private var needsWorkList: [PatternStat] {
        gameEngine.patternStats.filter { $0.isNeedsWork }
    }
    
    private var highMasteryList: [PatternStat] {
        gameEngine.patternStats.filter { $0.isHighMastery }
    }
    
    private let gridColumns = [GridItem(.adaptive(minimum: 120, maximum: 200), spacing: 8)]
    
    var body: some View {
        NavigationStack {
            ZStack {
                (isLightMode ? Color(red: 0.96, green: 0.96, blue: 0.98) : Color.black).ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 18) {
                        // App Logo Header with Playful Product Zone Style
                        VStack(spacing: 12) {
                            Image("Logo")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 86, height: 86)
                                .cornerRadius(20)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(isLightMode ? Color.black : Color.white.opacity(0.8), lineWidth: 2)
                                )
                                .shadow(color: isLightMode ? Color.black.opacity(0.25) : Color.black.opacity(0.8), radius: 0, x: 3, y: 3)
                            
                            VStack(spacing: 2) {
                                Text("GALES")
                                    .font(.system(size: 22, weight: .black, design: .monospaced))
                                    .tracking(4)
                                    .foregroundColor(isLightMode ? .black : .white)
                                
                                Text("GAMIFIED ALGORITHMIC LEARNING ENGINE")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .tracking(1.5)
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding(.vertical, 10)
                        
                        // Naked Segmented Control Slider for Theme
                        // Hidden for zones that force dark mode
                        if gameEngine.currentZone.supportsLightMode {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("THEME FOCUS")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
                                
                                Picker("Theme Focus", selection: $themePreference) {
                                    Text("Auto").tag("auto")
                                    Text("Light").tag("light")
                                    Text("Dark").tag("dark")
                                }
                                .pickerStyle(.segmented)
                                .onChange(of: themePreference) { _ in
                                    HapticManager.shared.selection()
                                }
                            }
                        } else {
                            HStack(spacing: 6) {
                                Image(systemName: "moon.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(.gray)
                                Text("DARK MODE LOCKED — \(gameEngine.currentZone.title.uppercased()) ZONE")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(.gray)
                            }
                            .padding(.vertical, 4)
                        }
                        
                        #if DEBUG
                        // Developer Debug Tools (debug builds only)
                        developerDebugSection
                        #endif

                        
                        apiKeySection
                        salaryCard
                        
                        if !needsWorkList.isEmpty {
                            needsWorkSection
                        }
                        
                        if !unexploredList.isEmpty {
                            unexploredSection
                        }
                        
                        if !highMasteryList.isEmpty {
                            highMasterySection
                        }
                        
                        fullSkillMatrixSection
                        resetProgressSection
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Settings & Matrix")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(isLightMode ? .blue : .cyan)
                    .fontWeight(.bold)
                }
            }
        }
        .preferredColorScheme(isLightMode ? .light : .dark)
    }
    
    // MARK: - Sections
    
    private var developerDebugSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "ladybug.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.orange)
                Text("DEVELOPER DEBUG OVERRIDES")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundColor(.orange)
                Spacer()
                Text("TESTING ONLY")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    .cornerRadius(4)
            }
            
            zoneSelectorSection
            companySurgeSelectorSection
        }
        .padding(12)
        .background(Color.orange.opacity(0.08))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
    
    private var zoneSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ZONE ALTITUDE SELECTOR")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ZoneType.allCases, id: \.rawValue) { zone in
                        let isSelected = (gameEngine.currentZoneIndex == zone.rawValue)
                        let primary = zone.primaryColor(isLightMode: isLightMode)
                        
                        Button(action: {
                            HapticManager.shared.selection()
                            gameEngine.currentZoneIndex = zone.rawValue
                            gameEngine.currentZone = zone
                            gameEngine.loadNextChallenge(isImmediate: true)
                        }) {
                            HStack(spacing: 6) {
                                Text("Z\(zone.rawValue)")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                Text(zone.title)
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundColor(isSelected ? (isLightMode ? .white : .black) : primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(isSelected ? primary : primary.opacity(0.12))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(primary.opacity(0.4), lineWidth: 1)
                            )
                        }
                    }
                }
            }
        }
    }
    
    private var companySurgeSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("COMPANY SURGE SELECTOR")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
                
                Spacer()
                
                if gameEngine.activeCompanySurge != .none {
                    Text("ACTIVE: \(surgeDisplayName(gameEngine.activeCompanySurge))")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundColor(gameEngine.activeCompanySurge.primaryColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(gameEngine.activeCompanySurge.primaryColor.opacity(0.15))
                        .cornerRadius(4)
                }
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    let sortedSurges: [CompanySurge] = [.none] + CompanySurge.allCases.filter { $0 != .none }
                    ForEach(sortedSurges, id: \.rawValue) { surge in
                        let isSelected = (gameEngine.activeCompanySurge == surge)
                        let primary = surge == .none ? (isLightMode ? Color(white: 0.4) : Color.gray) : surge.primaryColor
                        let displayName = surgeDisplayName(surge)
                        
                        Button(action: {
                            HapticManager.shared.selection()
                            gameEngine.debugStartInterview(gameEngine.activeCompanySurge == surge ? .none : surge)
                        }) {
                            HStack(spacing: 6) {
                                if let logoName = surge.logoImageName {
                                    Image(logoName)
                                        .resizable()
                                        .renderingMode(.template)
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 12, height: 12)
                                } else {
                                    Image(systemName: surge.badgeIcon)
                                        .font(.system(size: 10, weight: .bold))
                                }
                                Text(displayName)
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .foregroundColor(isSelected ? (surge.isLightSurge ? .black : .white) : primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Group {
                                    if surge == .none {
                                        Capsule()
                                            .fill(primary.opacity(isSelected ? 0.3 : 0.12))
                                    } else if surge.usesFrostedButton {
                                        Capsule()
                                            .fill(primary.opacity(isSelected ? 0.35 : 0.15))
                                            .background(.ultraThinMaterial)
                                            .clipShape(Capsule())
                                    } else {
                                        if #available(iOS 26.0, *) {
                                            Capsule()
                                                .fill(primary.opacity(isSelected ? 0.3 : 0.08))
                                                .glassEffect(.regular)
                                                .clipShape(Capsule())
                                        } else {
                                            Capsule()
                                                .fill(primary.opacity(isSelected ? 0.3 : 0.12))
                                                .background(.ultraThinMaterial)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                            )
                            .overlay(
                                Capsule()
                                    .stroke(primary.opacity(0.4), lineWidth: 1)
                            )
                        }
                    }
                }
            }
        }
    }
    
    private func surgeDisplayName(_ surge: CompanySurge) -> String {
        switch surge {
        case .none:
            return "OFF"
        case .scale:
            return "SCALE AI"
        case .janeStreet:
            return "JANE STREET"
        default:
            let rawTitle = surge.title
            return rawTitle.replacingOccurrences(of: " SURGE", with: "")
        }
    }
    
    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("GEMINI API KEY")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(isLightMode ? .blue : .cyan)
                Spacer()
                healthBadge
            }
            
            Text("Optional. Powers AI grading, lessons and fresh questions. Stored in the device Keychain.")
                .font(.system(size: 12))
                .foregroundColor(isLightMode ? Color(white: 0.3) : .gray)
            
            HStack(spacing: 8) {
                SecureField("Enter Gemini API key...", text: $apiKey)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(10)
                    .background(isLightMode ? Color(white: 0.94) : Color(white: 0.05))
                    .cornerRadius(8)
                    .foregroundColor(isLightMode ? .black : .white)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(isLightMode ? Color.black.opacity(0.15) : Color.white.opacity(0.15), lineWidth: 1))
                    .onSubmit {
                        GeminiKeyStore.save(apiKey)
                    }
                
                Button(action: {
                    GeminiKeyStore.save(apiKey)
                    gameEngine.testGeminiAPIKey(apiKey)
                }) {
                    Text("Save & Verify")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isLightMode ? .white : .black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(isLightMode ? Color.blue : Color.cyan)
                        .cornerRadius(8)
                }
            }
        }
        .padding(14)
        .background(cardBackground(borderColor: isLightMode ? Color.blue.opacity(0.3) : Color.cyan.opacity(0.25)))
        .onDisappear {
            // Persist whatever is in the field when Settings closes.
            GeminiKeyStore.save(apiKey)
        }
    }
    
    @ViewBuilder
    private var healthBadge: some View {
        switch gameEngine.apiKeyHealth {
        case .healthy:
            badgeText("HEALTHY", color: .green)
        case .unhealthy:
            badgeText("UNHEALTHY", color: .red)
        case .testing:
            badgeText("TESTING...", color: .orange)
        case .notTested:
            badgeText("NOT TESTED", color: .gray)
        }
    }
    
    private func badgeText(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .black, design: .monospaced))
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(color.opacity(0.15))
            .cornerRadius(4)
    }
    
    private var salaryCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(gameEngine.bestOffer.map { "BEST OFFER · \($0.surge.companyName.uppercased())" } ?? "NO OFFERS YET")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
                    Text(gameEngine.sweTitle)
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(isLightMode ? Color(red: 0.1, green: 0.1, blue: 0.1) : .white)
                }
                Spacer()
                Text(gameEngine.sweTC.isEmpty ? "—" : gameEngine.sweTC)
                    .font(.system(size: 22, weight: .heavy, design: .monospaced))
                    .foregroundColor(isLightMode ? Color(red: 0.1, green: 0.6, blue: 0.3) : Color(red: 0.13, green: 0.85, blue: 0.45))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(red: 0.13, green: 0.85, blue: 0.45).opacity(isLightMode ? 0.2 : 0.15))
                    .cornerRadius(8)
            }
            
            Divider().background(isLightMode ? Color.black.opacity(0.1) : Color.white.opacity(0.1))
            
            HStack(spacing: 12) {
                StatBox(label: "Day Streak", value: "\(gameEngine.streak)", isLightMode: isLightMode)
                StatBox(label: "Offers Landed", value: "\(gameEngine.interviewsPassed)", isLightMode: isLightMode)
                StatBox(label: "Solved", value: "\(gameEngine.totalQuestionsAnswered)", isLightMode: isLightMode)
            }
        }
        .padding(14)
        .background(cardBackground(borderColor: isLightMode ? Color.black.opacity(0.1) : Color.white.opacity(0.12)))
    }
    
    private var needsWorkSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "chart.line.downtrend.xyaxis")
                    .foregroundColor(.red)
                Text("NEEDS WORK / DECLINING")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(.red)
            }
            
            LazyVGrid(columns: gridColumns, spacing: 8) {
                ForEach(needsWorkList) { item in
                    SkillBadge(title: item.name, subtitle: "\(item.accuracy)%", color: .red)
                }
            }
        }
        .padding(14)
        .background(cardBackground(borderColor: Color.red.opacity(0.3)))
    }
    
    private var unexploredSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
                Text("UNEXPLORED PATTERNS (\(unexploredList.count))")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
            }
            
            LazyVGrid(columns: gridColumns, spacing: 8) {
                ForEach(unexploredList) { item in
                    SkillBadge(title: item.name, subtitle: "Unexplored", color: isLightMode ? Color(white: 0.4) : .gray)
                }
            }
        }
        .padding(14)
        .background(cardBackground(borderColor: isLightMode ? Color.black.opacity(0.1) : Color.white.opacity(0.1)))
    }
    
    private var highMasterySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundColor(.green)
                Text("HIGH MASTERY")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(.green)
            }
            
            LazyVGrid(columns: gridColumns, spacing: 8) {
                ForEach(highMasteryList) { item in
                    SkillBadge(title: item.name, subtitle: "\(item.accuracy)%", color: .green)
                }
            }
        }
        .padding(14)
        .background(cardBackground(borderColor: Color.green.opacity(0.3)))
    }
    
    private var fullSkillMatrixSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SKILL MAP")
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundColor(isLightMode ? .blue : .cyan)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 10)], spacing: 10) {
                ForEach(gameEngine.patternStats) { item in
                    SkillTile(item: item, isLightMode: isLightMode)
                }
            }
        }
        .padding(14)
        .background(cardBackground(borderColor: isLightMode ? Color.blue.opacity(0.2) : Color.cyan.opacity(0.2)))
    }
    
    private var resetProgressSection: some View {
        VStack(spacing: 10) {
            Button(role: .destructive, action: {
                showResetConfirmation = true
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("RESET ALL PROGRESS")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                }
                .foregroundColor(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.red.opacity(isLightMode ? 0.08 : 0.15))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.red.opacity(0.3), lineWidth: 1)
                )
            }
            .confirmationDialog(
                "Reset All Progress?",
                isPresented: $showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset Everything (Keep Gemini Key)", role: .destructive) {
                    HapticManager.shared.notification(.warning)
                    gameEngine.resetAllProgressExceptApiKey()
                    themePreference = "auto"
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will reset your skill rating, streak, offers, recruiter interest, reviews, current zone, and skill matrix back to default values. Your Gemini API key will NOT be deleted.")
            }
            
            Text("Resets streak, offers, zone, reviews, and skill matrix. Keeps your Gemini API Key intact.")
                .font(.system(size: 10))
                .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }
    
    private func cardBackground(borderColor: Color) -> some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(isLightMode ? Color.white : Color(white: 0.08))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(borderColor, lineWidth: 1))
    }
}

// MARK: - Subviews for Fast Type Checking

struct StatBox: View {
    let label: String
    let value: String
    var isLightMode: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(isLightMode ? Color(white: 0.4) : .gray)
            Text(value)
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                .foregroundColor(isLightMode ? Color(red: 0.1, green: 0.1, blue: 0.1) : .white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SkillBadge: View {
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .lineLimit(1)
            Text(subtitle)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .opacity(0.8)
        }
        .font(.system(size: 11, weight: .bold))
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12))
        .cornerRadius(6)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(color.opacity(0.3), lineWidth: 1))
    }
}

/// Skill-map tile: pattern icon inside an accuracy ring.
struct SkillTile: View {
    let item: PatternStat
    var isLightMode: Bool = false
    
    private var color: Color {
        if item.isUnexplored { return isLightMode ? Color(white: 0.6) : .gray }
        if item.isHighMastery { return .green }
        if item.isNeedsWork { return .red }
        return .orange
    }
    
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(color.opacity(0.2), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: item.isUnexplored ? 0 : CGFloat(item.accuracy) / 100)
                    .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: PatternCatalog.symbol(for: item.name))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(item.isUnexplored ? color : (isLightMode ? .black : .white))
            }
            .frame(width: 54, height: 54)
            Text(item.name)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(isLightMode ? Color(white: 0.15) : .white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(item.isUnexplored ? "NEW" : "\(item.accuracy)% · \(item.totalAnswered)")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(isLightMode ? Color.black.opacity(0.03) : Color.white.opacity(0.05)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.isUnexplored ? "\(item.name), not tried yet" : "\(item.name), \(item.accuracy) percent over \(item.totalAnswered) questions")
    }
}

