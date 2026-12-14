import UIKit
import CoreHaptics

final class HapticManager {
    static let shared = HapticManager()
    private var engine: CHHapticEngine?
    
    private init() {
        prepareHaptics()
    }
    
    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            try engine?.start()
        } catch {
            print("Haptic Engine initialization error: \(error)")
        }
    }
    
    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
    
    func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
    
    func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }
    
    func swipePeek(dragOffset: CGFloat) {
        // Subtle selection feedback as user pulls up
        let step = Int(abs(dragOffset)) % 25
        if step == 0 && abs(dragOffset) > 10 {
            impact(.light)
        }
    }
    
    func swipeCommit() {
        impact(.medium)
    }
    
    func answerResult(isCorrect: Bool) {
        if isCorrect {
            notification(.success)
        } else {
            notification(.error)
        }
    }
    
    func lightImpact() {
        impact(.light)
    }
    
    func mediumImpact() {
        impact(.medium)
    }
    
    func selectionChanged() {
        selection()
    }
    
    func zoneTransition() {
        notification(.warning)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.impact(.heavy)
        }
    }
}
