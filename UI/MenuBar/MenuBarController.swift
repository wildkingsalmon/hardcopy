import AppKit
import SwiftUI

@MainActor
final class MenuBarController: NSObject {
    private var statusItem: NSStatusItem?
    private var appState: AppState

    // Terminal green color for recording state
    private let terminalGreen = NSColor(red: 0.0, green: 1.0, blue: 0.4, alpha: 1.0)

    init(appState: AppState) {
        self.appState = appState
        super.init()
    }

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = createCassetteIcon(isRecording: false)
        }

        updateMenu()
    }

    func updateIcon(isRecording: Bool) {
        guard let button = statusItem?.button else { return }
        button.image = createCassetteIcon(isRecording: isRecording)
    }

    /// Creates a cassette tape icon - distinctive silhouette for the menu bar
    private func createCassetteIcon(isRecording: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let color: NSColor = isRecording ? self.terminalGreen : .black

            // Cassette body - rounded rectangle
            let bodyRect = NSRect(x: 1, y: 4, width: 16, height: 10)
            let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 2, yRadius: 2)

            // Left reel hole
            let leftReelCenter = NSPoint(x: 5.5, y: 9)
            let leftReelPath = NSBezierPath(ovalIn: NSRect(
                x: leftReelCenter.x - 2.5,
                y: leftReelCenter.y - 2.5,
                width: 5,
                height: 5
            ))

            // Right reel hole
            let rightReelCenter = NSPoint(x: 12.5, y: 9)
            let rightReelPath = NSBezierPath(ovalIn: NSRect(
                x: rightReelCenter.x - 2.5,
                y: rightReelCenter.y - 2.5,
                width: 5,
                height: 5
            ))

            // Tape window at bottom
            let windowRect = NSRect(x: 5, y: 4.5, width: 8, height: 2)
            let windowPath = NSBezierPath(roundedRect: windowRect, xRadius: 0.5, yRadius: 0.5)

            // Create compound path with holes using even-odd winding rule
            let compoundPath = NSBezierPath()
            compoundPath.append(bodyPath)
            compoundPath.append(leftReelPath)
            compoundPath.append(rightReelPath)
            compoundPath.append(windowPath)
            compoundPath.windingRule = .evenOdd

            // Fill the compound path
            color.setFill()
            compoundPath.fill()

            // Small center dots in reels (spindle holes)
            let leftDot = NSBezierPath(ovalIn: NSRect(x: leftReelCenter.x - 0.75, y: leftReelCenter.y - 0.75, width: 1.5, height: 1.5))
            let rightDot = NSBezierPath(ovalIn: NSRect(x: rightReelCenter.x - 0.75, y: rightReelCenter.y - 0.75, width: 1.5, height: 1.5))
            leftDot.fill()
            rightDot.fill()

            return true
        }

        image.isTemplate = !isRecording
        return image
    }

    private func updateMenu() {
        let menu = NSMenu()

        // Recording controls
        if appState.isRecording {
            let recordingItem = NSMenuItem(
                title: "Recording: \(appState.formattedDuration)",
                action: nil,
                keyEquivalent: ""
            )
            recordingItem.isEnabled = false
            menu.addItem(recordingItem)

            menu.addItem(NSMenuItem(
                title: "Stop Recording",
                action: #selector(stopRecording),
                keyEquivalent: "r"
            ))
        } else {
            menu.addItem(NSMenuItem(
                title: "Start Recording",
                action: #selector(startRecording),
                keyEquivalent: "r"
            ))
        }

        menu.addItem(NSMenuItem.separator())

        // Recent recordings
        if !appState.recentRecordings.isEmpty {
            let recentItem = NSMenuItem(title: "Recent Recordings", action: nil, keyEquivalent: "")
            recentItem.isEnabled = false
            menu.addItem(recentItem)

            for recording in appState.recentRecordings.prefix(5) {
                let item = NSMenuItem(
                    title: recording.displayName,
                    action: #selector(openRecording(_:)),
                    keyEquivalent: ""
                )
                item.representedObject = recording
                menu.addItem(item)
            }

            menu.addItem(NSMenuItem.separator())
        }

        // Input source
        let inputMenu = NSMenu()
        let micItem = NSMenuItem(title: "Microphone", action: #selector(selectMicrophone), keyEquivalent: "")
        micItem.state = appState.selectedInputSource == .microphone ? .on : .off
        inputMenu.addItem(micItem)

        let sysItem = NSMenuItem(title: "System Audio", action: #selector(selectSystemAudio), keyEquivalent: "")
        sysItem.state = appState.selectedInputSource == .systemAudio ? .on : .off
        inputMenu.addItem(sysItem)

        let inputItem = NSMenuItem(title: "Input Source", action: nil, keyEquivalent: "")
        inputItem.submenu = inputMenu
        menu.addItem(inputItem)

        // Templates
        let templateMenu = NSMenu()
        for template in appState.availableTemplates {
            let item = NSMenuItem(
                title: template.name,
                action: #selector(selectTemplate(_:)),
                keyEquivalent: ""
            )
            item.representedObject = template
            item.state = appState.selectedTemplate?.id == template.id ? .on : .off
            templateMenu.addItem(item)
        }

        let templateItem = NSMenuItem(title: "Template", action: nil, keyEquivalent: "")
        templateItem.submenu = templateMenu
        menu.addItem(templateItem)

        menu.addItem(NSMenuItem.separator())

        // Actions
        menu.addItem(NSMenuItem(
            title: "Open Hardcopy Folder",
            action: #selector(openFolder),
            keyEquivalent: ""
        ))

        menu.addItem(NSMenuItem(
            title: "Ask Hardcopy...",
            action: #selector(showQuery),
            keyEquivalent: "f"
        ))

        menu.addItem(NSMenuItem.separator())

        // Settings and Quit
        menu.addItem(NSMenuItem(
            title: "Settings...",
            action: #selector(showSettings),
            keyEquivalent: ","
        ))

        menu.addItem(NSMenuItem.separator())

        menu.addItem(NSMenuItem(
            title: "Quit Hardcopy",
            action: #selector(quit),
            keyEquivalent: "q"
        ))

        statusItem?.menu = menu

        for item in menu.items {
            item.target = self
        }
    }

    // MARK: - Actions

    @objc private func startRecording() {
        Task {
            await appState.startRecording()
            updateIcon(isRecording: true)
            updateMenu()
        }
    }

    @objc private func stopRecording() {
        Task {
            await appState.stopRecording()
            updateIcon(isRecording: false)
            updateMenu()
        }
    }

    @objc private func openRecording(_ sender: NSMenuItem) {
        guard let recording = sender.representedObject as? Recording else { return }
        appState.openRecording(recording)
    }

    @objc private func selectMicrophone() {
        appState.selectedInputSource = .microphone
        updateMenu()
    }

    @objc private func selectSystemAudio() {
        appState.selectedInputSource = .systemAudio
        updateMenu()
    }

    @objc private func selectTemplate(_ sender: NSMenuItem) {
        guard let template = sender.representedObject as? Template else { return }
        appState.selectedTemplate = template
        updateMenu()
    }

    @objc private func openFolder() {
        appState.openHardcopyFolder()
    }

    @objc private func showQuery() {
        appState.showQueryWindow()
    }

    @objc private func showSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - NSImage Extension

extension NSImage {
    func tinted(with color: NSColor) -> NSImage {
        let image = self.copy() as! NSImage
        image.lockFocus()
        color.set()
        let rect = NSRect(origin: .zero, size: image.size)
        rect.fill(using: .sourceAtop)
        image.unlockFocus()
        return image
    }
}
