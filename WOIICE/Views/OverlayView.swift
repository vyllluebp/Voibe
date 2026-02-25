import SwiftUI

struct OverlayView: View {
    @ObservedObject var model: OverlayStateModel

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.black.opacity(0.82))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )

            VStack(spacing: 10) {
                if model.mode == .recording {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 10, height: 10)
                        Text("REC")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(Self.formattedTime(model.elapsedSec))
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.9))
                    }

                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(0..<16, id: \.self) { index in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.green.opacity(0.9))
                                .frame(width: 8, height: barHeight(index: index))
                        }
                    }
                    .frame(height: 30)
                } else if model.mode == .transcribing {
                    VStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                        Text("Transcribing…")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(12)
        }
        .frame(width: 260, height: 100)
    }

    private func barHeight(index: Int) -> CGFloat {
        let base = CGFloat(max(0.03, model.level))
        let oscillation = 0.65 + CGFloat((index % 5)) * 0.08
        return max(4, min(28, 28 * base * oscillation))
    }

    private static func formattedTime(_ value: TimeInterval) -> String {
        let total = Int(value.rounded())
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
