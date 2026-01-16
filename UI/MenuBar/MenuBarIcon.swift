import SwiftUI
import AppKit

struct MenuBarIcon: View {
    let isRecording: Bool

    // Terminal green for recording state
    private let terminalGreen = Color(red: 0.0, green: 1.0, blue: 0.4)

    var body: some View {
        Image(nsImage: createAudioBarsIcon())
    }

    private func createAudioBarsIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let color: NSColor = isRecording
                ? NSColor(red: 0.0, green: 1.0, blue: 0.4, alpha: 1.0)
                : .black

            color.setFill()

            // Three audio bars - like an equalizer
            let barWidth: CGFloat = 3
            let gap: CGFloat = 2
            let totalWidth = (barWidth * 3) + (gap * 2)
            let startX = (18 - totalWidth) / 2

            // Left bar (medium height)
            let leftBar = NSBezierPath(roundedRect: NSRect(
                x: startX,
                y: 5,
                width: barWidth,
                height: 8
            ), xRadius: 1, yRadius: 1)
            leftBar.fill()

            // Middle bar (tall)
            let middleBar = NSBezierPath(roundedRect: NSRect(
                x: startX + barWidth + gap,
                y: 3,
                width: barWidth,
                height: 12
            ), xRadius: 1, yRadius: 1)
            middleBar.fill()

            // Right bar (short)
            let rightBar = NSBezierPath(roundedRect: NSRect(
                x: startX + (barWidth + gap) * 2,
                y: 6,
                width: barWidth,
                height: 6
            ), xRadius: 1, yRadius: 1)
            rightBar.fill()

            return true
        }

        image.isTemplate = !isRecording
        return image
    }
}

#Preview {
    HStack(spacing: 20) {
        MenuBarIcon(isRecording: false)
        MenuBarIcon(isRecording: true)
    }
    .padding()
    .background(Color.gray)
}
