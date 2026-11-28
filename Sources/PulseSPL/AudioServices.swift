import AVFoundation
import Combine
import Foundation

@MainActor
final class SPLMeter: ObservableObject {
    @Published private(set) var dbFS: Double = -80
    @Published private(set) var maximumDBFS: Double = -80
    @Published private(set) var isRunning = false
    @Published private(set) var permissionDenied = false
    @Published var calibrationOffset: Double? = UserDefaults.standard.object(forKey: "splCalibrationOffset") as? Double

    private let engine = AVAudioEngine()

    var calibratedDB: Double? {
        guard let calibrationOffset else { return nil }
        return max(0, dbFS + calibrationOffset)
    }

    var maximumCalibratedDB: Double? {
        guard let calibrationOffset else { return nil }
        return max(0, maximumDBFS + calibrationOffset)
    }

    func start() {
        guard !isRunning else { return }
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                guard granted else {
                    self.permissionDenied = true
                    return
                }
                self.configureAndStart()
            }
        }
    }

    private func configureAndStart() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
                guard let channel = buffer.floatChannelData?[0] else { return }
                let count = Int(buffer.frameLength)
                guard count > 0 else { return }
                var sum: Float = 0
                for index in 0..<count {
                    let sample = channel[index]
                    sum += sample * sample
                }
                let rms = sqrt(sum / Float(count))
                let level = 20 * log10(max(rms, 0.00001))
                Task { @MainActor in
                    guard let self else { return }
                    self.dbFS = Double(level)
                    self.maximumDBFS = max(self.maximumDBFS, Double(level))
                }
            }
            engine.prepare()
            try engine.start()
            isRunning = true
            permissionDenied = false
        } catch {
            isRunning = false
        }
    }

    func stop() {
        guard isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
    }

    func resetMaximum() {
        maximumDBFS = dbFS
    }

    func calibrate(referenceDB: Double) {
        calibrationOffset = referenceDB - dbFS
        UserDefaults.standard.set(calibrationOffset, forKey: "splCalibrationOffset")
    }

    func clearCalibration() {
        calibrationOffset = nil
        UserDefaults.standard.removeObject(forKey: "splCalibrationOffset")
    }
}

enum ToneWaveform: String, CaseIterable, Identifiable {
    case sine = "SINE"
    case square = "SQUARE"
    case triangle = "TRIANGLE"
    case sawtooth = "SAWTOOTH"

    var id: String { rawValue }

    func sample(phase: Double) -> Double {
        switch self {
        case .sine:
            return sin(phase * 2 * .pi)
        case .square:
            return sin(phase * 2 * .pi) >= 0 ? 1 : -1
        case .triangle:
            return 1 - 4 * abs((phase - floor(phase)) - 0.5)
        case .sawtooth:
            return 2 * (phase - floor(phase)) - 1
        }
    }
}

@MainActor
final class ToneGenerator: ObservableObject {
    @Published var frequency: Double = 50
    @Published var volume: Double = 0.35
    @Published var waveform: ToneWaveform = .sine
    @Published private(set) var isPlaying = false

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let sampleRate = 44_100.0

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1))
    }

    func start() {
        guard !isPlaying else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
            try engine.start()
            playCurrentBuffer()
            isPlaying = true
        } catch {
            isPlaying = false
        }
    }

    func stop() {
        player.stop()
        engine.stop()
        isPlaying = false
    }

    func refreshTone() {
        guard isPlaying else { return }
        player.stop()
        playCurrentBuffer()
    }

    private func playCurrentBuffer() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleRate)) else { return }
        buffer.frameLength = buffer.frameCapacity
        guard let samples = buffer.floatChannelData?[0] else { return }

        let safeFrequency = min(max(frequency, 10), 20_000)
        let amplitude = Float(min(max(volume, 0), 1)) * 0.8
        for index in 0..<Int(buffer.frameLength) {
            let phase = (Double(index) * safeFrequency / sampleRate).truncatingRemainder(dividingBy: 1)
            samples[index] = Float(waveform.sample(phase: phase)) * amplitude
        }
        player.volume = 1
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()
    }
}
