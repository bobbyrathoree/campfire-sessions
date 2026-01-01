import AVFoundation
import SwiftUI

/// Manages ambient and interaction sounds for the meditative experience
/// Provides meditative ambient drone and subtle UI feedback sounds
@MainActor
final class SoundManager: ObservableObject {
    static let shared = SoundManager()

    // MARK: - Published State

    @Published var isSoundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isSoundEnabled, forKey: "soundEnabled")
            if isSoundEnabled {
                startAmbient()
            } else {
                stopAllSounds()
            }
        }
    }

    @Published var ambientVolume: Float = 0.3 {
        didSet {
            ambientPlayer?.volume = ambientVolume
        }
    }

    @Published var effectsVolume: Float = 0.5

    // MARK: - Audio Players

    private var ambientPlayer: AVAudioPlayer?
    private var effectPlayers: [SoundEffect: AVAudioPlayer] = [:]

    // MARK: - Initialization

    private init() {
        self.isSoundEnabled = UserDefaults.standard.bool(forKey: "soundEnabled")
        setupAudioSession()
        preloadSounds()
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .ambient,
                mode: .default,
                options: [.mixWithOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }

    private func preloadSounds() {
        // Preload effect sounds for instant playback
        for effect in SoundEffect.allCases {
            if let url = effect.url {
                do {
                    let player = try AVAudioPlayer(contentsOf: url)
                    player.prepareToPlay()
                    effectPlayers[effect] = player
                } catch {
                    print("Failed to load sound \(effect.rawValue): \(error)")
                }
            }
        }
    }

    // MARK: - Ambient Sound

    func startAmbient() {
        guard isSoundEnabled else { return }
        guard ambientPlayer == nil || ambientPlayer?.isPlaying == false else { return }

        if let url = Bundle.main.url(forResource: "monument_hum", withExtension: "mp3") {
            do {
                ambientPlayer = try AVAudioPlayer(contentsOf: url)
                ambientPlayer?.numberOfLoops = -1 // Loop forever
                ambientPlayer?.volume = ambientVolume
                ambientPlayer?.play()
            } catch {
                print("Failed to play ambient sound: \(error)")
            }
        }
    }

    func stopAmbient() {
        ambientPlayer?.stop()
        ambientPlayer = nil
    }

    func fadeOutAmbient(duration: TimeInterval = 1.0) {
        guard let player = ambientPlayer else { return }

        let steps = 20
        let interval = duration / Double(steps)
        let volumeStep = player.volume / Float(steps)

        Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak player] timer in
            guard let player = player else {
                timer.invalidate()
                return
            }

            player.volume -= volumeStep

            if player.volume <= 0 {
                player.stop()
                timer.invalidate()
            }
        }
    }

    // MARK: - Effect Sounds

    func play(_ effect: SoundEffect) {
        guard isSoundEnabled else { return }

        // Create new player for overlapping sounds
        if let url = effect.url {
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.volume = effectsVolume * effect.volumeMultiplier
                player.play()
            } catch {
                print("Failed to play effect \(effect.rawValue): \(error)")
            }
        }
    }

    // MARK: - Control

    func stopAllSounds() {
        ambientPlayer?.stop()
        ambientPlayer = nil
        effectPlayers.values.forEach { $0.stop() }
    }

    func toggleSound() {
        isSoundEnabled.toggle()
    }
}

// MARK: - Sound Effects

enum SoundEffect: String, CaseIterable {
    case tapSoft = "tap_soft"
    case sparkRise = "spark_rise"
    case taskComplete = "task_complete"
    case timerTick = "timer_tick"
    case timerComplete = "timer_complete"
    case voteSubmit = "vote_submit"
    case memberJoin = "member_join"
    case buttonPress = "button_press"

    var url: URL? {
        Bundle.main.url(forResource: rawValue, withExtension: "mp3")
    }

    /// Volume multiplier relative to base effects volume
    var volumeMultiplier: Float {
        switch self {
        case .tapSoft: return 0.5
        case .sparkRise: return 0.7
        case .taskComplete: return 0.8
        case .timerTick: return 0.3
        case .timerComplete: return 1.0
        case .voteSubmit: return 0.6
        case .memberJoin: return 0.7
        case .buttonPress: return 0.5
        }
    }
}

// MARK: - Sound Toggle View

/// A toggle button for enabling/disabling sounds
struct SoundToggle: View {
    @ObservedObject var soundManager = SoundManager.shared

    var body: some View {
        Button(action: {
            soundManager.toggleSound()
        }) {
            Image(systemName: soundManager.isSoundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(CampfireColors.mauve)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(soundManager.isSoundEnabled ? "Sound on" : "Sound off")
        .accessibilityHint("Tap to toggle ambient sounds")
    }
}

// MARK: - Haptic Feedback

/// Provides subtle haptic feedback for interactions
enum HapticFeedback {
    case light
    case medium
    case success
    case warning

    func trigger() {
        switch self {
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }
}

// MARK: - View Extension for Sound

extension View {
    /// Play a sound effect when this view appears
    func playOnAppear(_ effect: SoundEffect) -> some View {
        self.onAppear {
            SoundManager.shared.play(effect)
        }
    }

    /// Play a sound effect when tapped
    func playSoundOnTap(_ effect: SoundEffect = .tapSoft) -> some View {
        self.simultaneousGesture(
            TapGesture().onEnded { _ in
                SoundManager.shared.play(effect)
            }
        )
    }
}

// MARK: - Previews

#Preview("Sound Toggle") {
    HStack(spacing: 20) {
        SoundToggle()
        Text("Toggle Sound")
            .font(CampfireTheme.Typography.body)
            .foregroundColor(CampfireColors.mauve)
    }
    .padding()
    .background(CampfireColors.cream)
}
