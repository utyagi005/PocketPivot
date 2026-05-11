import UIKit

@MainActor
final class HapticManager {
    static let shared = HapticManager()

    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let impactGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let notificationGenerator = UINotificationFeedbackGenerator()

    private init() {
        selectionGenerator.prepare()
    }

    func fire(_ cue: FeedbackCue, isEnabled: Bool = true) {
        guard isEnabled else { return }

        switch cue {
        case .selection:
            selectionGenerator.selectionChanged()
        case .rotation:
            impactGenerator.impactOccurred(intensity: 0.55)
        case .placement:
            impactGenerator.impactOccurred(intensity: 0.8)
        case .clear:
            notificationGenerator.notificationOccurred(.success)
        case .invalid:
            notificationGenerator.notificationOccurred(.warning)
        case .gameOver:
            notificationGenerator.notificationOccurred(.error)
        }
    }
}
