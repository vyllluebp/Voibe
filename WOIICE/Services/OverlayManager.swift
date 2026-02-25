import Foundation
import AppKit
import SwiftUI

@MainActor
final class OverlayStateModel: ObservableObject {
    enum Mode {
        case hidden
        case recording
        case transcribing
    }

    @Published var mode: Mode = .hidden
    @Published var level: Float = 0
    @Published var elapsedSec: TimeInterval = 0
}

@MainActor
final class OverlayManager {
    let model = OverlayStateModel()

    private var panel: NSPanel?

    func showRecording(level: Float, elapsedSec: TimeInterval) {
        ensurePanel()
        model.mode = .recording
        model.level = level
        model.elapsedSec = elapsedSec
        panel?.orderFrontRegardless()
    }

    func showTranscribing() {
        ensurePanel()
        model.mode = .transcribing
        panel?.orderFrontRegardless()
    }

    func hide() {
        model.mode = .hidden
        panel?.orderOut(nil)
    }

    private func ensurePanel() {
        if panel != nil { return }

        let hostingView = NSHostingView(rootView: OverlayView(model: model))
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 260, height: 100),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true

        let contentView = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 100))
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor.clear.cgColor
        contentView.addSubview(hostingView)

        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: contentView.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])

        panel.contentView = contentView
        self.panel = panel

        if let screen = NSScreen.main {
            let frame = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(x: frame.midX - 130, y: frame.maxY - 130))
        }
    }
}
