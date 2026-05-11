import AudioToolbox

@MainActor
final class SoundManager {
    static let shared = SoundManager()

    private init() {}

    func play(_ cue: SoundCue, isEnabled: Bool = true) {
        guard isEnabled else { return }

        let soundID: SystemSoundID
        switch cue {
        case .select:
            soundID = 1104
        case .rotate:
            soundID = 1156
        case .place:
            soundID = 1103
        case .clear:
            soundID = 1322
        case .combo:
            soundID = 1325
        case .invalid:
            soundID = 1053
        case .reroll:
            soundID = 1110
        case .revive:
            soundID = 1025
        case .gameOver:
            soundID = 1006
        }

        AudioServicesPlaySystemSound(soundID)
    }
}
