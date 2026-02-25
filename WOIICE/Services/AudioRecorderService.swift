import Foundation
import AVFoundation

struct RecordingResult {
    let fileURL: URL
    let duration: TimeInterval
}

final class AudioRecorderService: NSObject, AVAudioRecorderDelegate {
    enum RecordingError: Error {
        case noRecorder
        case failedToStart
    }

    var onLevelUpdate: ((Float, TimeInterval) -> Void)?
    var onAutoStopped: (() -> Void)?

    private var recorder: AVAudioRecorder?
    private var meterTimer: Timer?
    private var recordingURL: URL?
    private var startedAt: Date?
    private var manualStopInFlight = false

    func start(maxDurationSec: TimeInterval?) throws -> URL {
        stopMeteringTimer()

        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent("dictation-\(UUID().uuidString).wav")

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]

        let recorder = try AVAudioRecorder(url: fileURL, settings: settings)
        recorder.delegate = self
        recorder.isMeteringEnabled = true
        recorder.prepareToRecord()

        manualStopInFlight = false
        let started: Bool
        if let maxDurationSec {
            started = recorder.record(forDuration: maxDurationSec)
        } else {
            started = recorder.record()
        }

        guard started else {
            throw RecordingError.failedToStart
        }

        self.recorder = recorder
        self.recordingURL = fileURL
        self.startedAt = Date()
        startMeteringTimer()

        return fileURL
    }

    func stop() throws -> RecordingResult {
        guard let recorder, let recordingURL else {
            throw RecordingError.noRecorder
        }

        manualStopInFlight = true
        recorder.stop()
        stopMeteringTimer()

        let duration = recorder.currentTime
        cleanupRecorderState()
        return RecordingResult(fileURL: recordingURL, duration: duration)
    }

    func isRecording() -> Bool {
        recorder?.isRecording == true
    }

    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully _: Bool) {
        stopMeteringTimer()
        if !manualStopInFlight {
            onAutoStopped?()
        }
    }

    private func startMeteringTimer() {
        meterTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 25.0, repeats: true) { [weak self] _ in
            guard let self, let recorder = self.recorder, recorder.isRecording else { return }
            recorder.updateMeters()

            let averagePower = recorder.averagePower(forChannel: 0)
            let level = max(0, min(1, pow(10, averagePower / 20)))
            let elapsed = self.startedAt.map { Date().timeIntervalSince($0) } ?? 0
            self.onLevelUpdate?(Float(level), elapsed)
        }
        RunLoop.main.add(meterTimer!, forMode: .common)
    }

    private func stopMeteringTimer() {
        meterTimer?.invalidate()
        meterTimer = nil
    }

    private func cleanupRecorderState() {
        recorder = nil
        recordingURL = nil
        startedAt = nil
        manualStopInFlight = false
    }
}
