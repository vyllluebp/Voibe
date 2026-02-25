import Foundation

final class LevelMeter {
    private var smoothedLevel: Float = 0
    private let smoothingFactor: Float = 0.2

    func process(level raw: Float) -> Float {
        smoothedLevel = (1 - smoothingFactor) * smoothedLevel + smoothingFactor * raw
        return smoothedLevel
    }

    func reset() {
        smoothedLevel = 0
    }
}
