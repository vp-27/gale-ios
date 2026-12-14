import SwiftUI

// Small popovers behind the header chips. Each answers one question:
//  - Zone:   "Where am I and how do I move up?"
//  - Streak: "Did I do today's session?"
//  - Career: "What have I earned and what's next?"

enum HeaderPopover: Hashable { case zone, streak, career }

private struct PopoverCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(18)
            .frame(width: 290, alignment: .leading)
            .presentationCompactAdaptation(.popover)
    }
}

private func popTitle(_ text: String, icon: String, color: Color) -> some View {
    Label(text, systemImage: icon)
        .font(.system(size: 17, weight: .heavy))
        .foregroundStyle(color)
}

private func popLine(_ text: String) -> some View {
    Text(text)
        .font(.system(size: 14))
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
}

// MARK: Zone

struct ZonePopoverContent: View {
    @ObservedObject var gameEngine: GameEngine
    var onOpenSettings: () -> Void

    private var zone: ZoneType { gameEngine.currentZone }
    private var next: ZoneType? { ZoneType(rawValue: zone.rawValue + 1) }

    var body: some View {
        PopoverCard {
            popTitle("\(zone.title) zone", icon: "map.fill", color: .primary)
            HStack(spacing: 5) {
                ForEach(0..<ZoneMastery.required, id: \.self) { idx in
                    Circle()
                        .fill(idx < gameEngine.zoneMasteryCorrect ? Color.green : Color.secondary.opacity(0.25))
                        .frame(width: 12, height: 12)
                }
                Text("\(gameEngine.zoneMasteryCorrect)/\(ZoneMastery.required)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            if let next {
                popLine("Get \(ZoneMastery.required) of your last \(ZoneMastery.window) right to reach \(next.title). Missing 4 of 5 sends you back a zone.")
            } else {
                popLine("This is the deepest zone. Keep your accuracy up to stay here.")
            }
            popLine("Interviews you pass here are \(CareerLevel.forZone(zone).code) offers.")
            Divider()
            Button {
                onOpenSettings()
            } label: {
                Label("Skill map & settings", systemImage: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
            }
        }
    }
}

// MARK: Streak

struct StreakPopoverContent: View {
    @ObservedObject var gameEngine: GameEngine

    private var lastSevenDays: [(label: String, done: Bool)] {
        let cal = Calendar.current
        let f = DateFormatter()
        f.dateFormat = "EEEEE"   // single-letter weekday
        let done = Set(gameEngine.streakDays)
        return (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            return (f.string(from: day), done.contains(GameEngine.dayString(day)))
        }
    }

    var body: some View {
        PopoverCard {
            popTitle(gameEngine.streak == 1 ? "1-day streak" : "\(gameEngine.streak)-day streak", icon: "flame.fill", color: .orange)
            HStack(spacing: 8) {
                ForEach(Array(lastSevenDays.enumerated()), id: \.offset) { _, day in
                    VStack(spacing: 4) {
                        Image(systemName: day.done ? "flame.circle.fill" : "circle")
                            .font(.system(size: 22))
                            .foregroundStyle(day.done ? Color.orange : Color.secondary.opacity(0.4))
                        Text(day.label)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if gameEngine.hasPlayedSessionToday {
                popLine("Today's done. Come back tomorrow to keep it going.")
            } else {
                popLine("Today: \(gameEngine.sessionTotal) of \(SessionRules.length) cards. Finish a session to keep your streak.")
            }
        }
    }
}

// MARK: Career

struct CareerPopoverContent: View {
    @ObservedObject var gameEngine: GameEngine

    var body: some View {
        PopoverCard {
            if let best = gameEngine.bestOffer {
                popTitle("\(best.surge.companyName) \(best.level.code)", icon: "briefcase.fill", color: .green)
                Text("\(best.level.title) · \(best.formattedComp)/yr")
                    .font(.system(size: 15, weight: .semibold))
            } else {
                popTitle("Intern", icon: "graduationcap.fill", color: .green)
                popLine("No offers yet. Correct answers fill the recruiter bar; when it's full you get an interview.")
            }

            let others = gameEngine.offerHistory.reversed().filter { $0 != gameEngine.bestOffer }.prefix(4)
            if !others.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("OTHER OFFERS")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(.secondary)
                    ForEach(Array(others.enumerated()), id: \.offset) { _, offer in
                        HStack {
                            Text("\(offer.surge.companyName) \(offer.level.code)")
                            Spacer()
                            Text(offer.formattedComp).foregroundStyle(.secondary)
                        }
                        .font(.system(size: 14, weight: .medium))
                    }
                }
            }

            Divider()
            let level = CareerLevel.forZone(gameEngine.currentZone)
            popLine("Interviews in \(gameEngine.currentZone.title) are \(level.code). Deeper zones mean higher levels and pay.")
        }
    }
}
