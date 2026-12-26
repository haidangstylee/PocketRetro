import AVFoundation
import Foundation

enum SoundEffect {
    case click
    case select
    case modeSwitch
    case lightToggle
    case petFeed
    case petHappy
    case petSleep
    case petClean
    case petError
    case snakeEat
    case snakeGameOver
    case snakeHighScore
    case clockChime
}

/// Real-time 8-bit chiptune square-wave synthesizer built on pre-rendered AVAudioPCMBuffer clips.
/// Zero audio-thread allocations/locks for rock-solid performance on iPhone 6s (A9) and modern iOS.
final class ChiptuneAudio {
    static let shared = ChiptuneAudio()

    private let engine = AVAudioEngine()
    private let sampleRate: Double = 22050.0
    private let format: AVAudioFormat
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private var isStarted = false
    private let defaultsKey = "pocketretro.soundEnabled"

    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: defaultsKey)
        }
    }

    private struct Tone {
        let freq: Double
        let duration: Double
        let duty: Double
        let volume: Float
        let isNoise: Bool

        init(_ freq: Double, _ duration: Double, duty: Double = 0.5, volume: Float = 0.22, noise: Bool = false) {
            self.freq = freq
            self.duration = duration
            self.duty = duty
            self.volume = volume
            self.isNoise = noise
        }
    }

    private var cache: [SoundEffect: AVAudioPCMBuffer] = [:]

    private init() {
        isEnabled = UserDefaults.standard.object(forKey: defaultsKey) as? Bool ?? true
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        configureSessionAndEngine()
        prebuildBuffers()
    }

    private func configureSessionAndEngine() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Audio session may fail on simulator or restricted environments; degrade silently.
        }

        for _ in 0..<4 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }

        do {
            try engine.start()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    func ensureRunning() {
        if !engine.isRunning {
            do {
                try engine.start()
                isStarted = true
            } catch {
                isStarted = false
            }
        }
    }

    private func prebuildBuffers() {
        cache[.click] = synthesize([Tone(880, 0.025, duty: 0.25, volume: 0.14)])
        cache[.select] = synthesize([
            Tone(659, 0.045, duty: 0.5, volume: 0.18),
            Tone(988, 0.06, duty: 0.5, volume: 0.18)
        ])
        cache[.modeSwitch] = synthesize([
            Tone(440, 0.04, duty: 0.25, volume: 0.18),
            Tone(587, 0.04, duty: 0.25, volume: 0.18),
            Tone(784, 0.07, duty: 0.5, volume: 0.18)
        ])
        cache[.lightToggle] = synthesize([
            Tone(1175, 0.028, duty: 0.5, volume: 0.14),
            Tone(1568, 0.035, duty: 0.5, volume: 0.10)
        ])
        cache[.petFeed] = synthesize([
            Tone(523, 0.06, volume: 0.2),
            Tone(659, 0.06, volume: 0.2),
            Tone(523, 0.05, volume: 0.18),
            Tone(784, 0.09, volume: 0.22)
        ])
        cache[.petHappy] = synthesize([
            Tone(523, 0.055, volume: 0.2),
            Tone(659, 0.055, volume: 0.2),
            Tone(784, 0.055, volume: 0.2),
            Tone(1047, 0.12, volume: 0.22)
        ])
        cache[.petSleep] = synthesize([
            Tone(494, 0.10, duty: 0.5, volume: 0.16),
            Tone(392, 0.12, duty: 0.5, volume: 0.14),
            Tone(330, 0.18, duty: 0.5, volume: 0.12)
        ])
        cache[.petClean] = synthesize([
            Tone(880, 0.04, duty: 0.25, volume: 0.16),
            Tone(1047, 0.04, duty: 0.25, volume: 0.16),
            Tone(1319, 0.08, duty: 0.25, volume: 0.18)
        ])
        cache[.petError] = synthesize([
            Tone(220, 0.08, duty: 0.5, volume: 0.2),
            Tone(175, 0.12, duty: 0.5, volume: 0.2)
        ])
        cache[.snakeEat] = synthesize([
            Tone(587, 0.035, duty: 0.25, volume: 0.20),
            Tone(988, 0.055, duty: 0.5, volume: 0.22)
        ])
        cache[.snakeGameOver] = synthesize([
            Tone(392, 0.09, duty: 0.5, volume: 0.22),
            Tone(330, 0.09, duty: 0.5, volume: 0.22),
            Tone(262, 0.11, duty: 0.5, volume: 0.22),
            Tone(180, 0.22, duty: 0.5, volume: 0.20, noise: true)
        ])
        cache[.snakeHighScore] = synthesize([
            Tone(523, 0.07, volume: 0.2),
            Tone(659, 0.07, volume: 0.2),
            Tone(784, 0.07, volume: 0.2),
            Tone(1047, 0.09, volume: 0.22),
            Tone(784, 0.07, volume: 0.2),
            Tone(1047, 0.16, volume: 0.24)
        ])
        cache[.clockChime] = synthesize([
            Tone(1047, 0.08, duty: 0.5, volume: 0.18),
            Tone(0, 0.04, volume: 0),
            Tone(1047, 0.14, duty: 0.5, volume: 0.18)
        ])
    }

    private func synthesize(_ tones: [Tone]) -> AVAudioPCMBuffer? {
        let totalSamples = tones.reduce(0) { $0 + max(1, Int($1.duration * sampleRate)) }
        guard totalSamples > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalSamples)) else {
            return nil
        }
        buffer.frameLength = AVAudioFrameCount(totalSamples)
        guard let data = buffer.floatChannelData?[0] else { return nil }

        var offset = 0
        var lfsr: UInt16 = 0xACE1
        for tone in tones {
            let count = max(1, Int(tone.duration * sampleRate))
            var phase = 0.0
            let phaseInc = tone.freq / sampleRate
            for i in 0..<count {
                let envelope: Float
                let fadeSamples = min(40, count / 4)
                if i < fadeSamples {
                    envelope = Float(i) / Float(max(1, fadeSamples))
                } else if i > count - fadeSamples {
                    envelope = Float(count - i) / Float(max(1, fadeSamples))
                } else {
                    envelope = 1.0
                }

                let sample: Float
                if tone.freq <= 0 {
                    sample = 0
                } else if tone.isNoise {
                    if i % 8 == 0 {
                        let bit = ((lfsr >> 0) ^ (lfsr >> 2) ^ (lfsr >> 3) ^ (lfsr >> 5)) & 1
                        lfsr = (lfsr >> 1) | (bit << 15)
                    }
                    sample = (lfsr & 1) == 1 ? tone.volume : -tone.volume
                } else {
                    phase += phaseInc
                    if phase >= 1.0 { phase -= 1.0 }
                    sample = phase < tone.duty ? tone.volume : -tone.volume
                }

                data[offset + i] = sample * envelope
            }
            offset += count
        }
        return buffer
    }

    func play(_ effect: SoundEffect) {
        guard isEnabled, let buffer = cache[effect] else { return }
        ensureRunning()
        guard isStarted, !players.isEmpty else { return }

        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
}
