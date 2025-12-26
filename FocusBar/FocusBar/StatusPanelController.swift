//
//  StatusPanelController.swift
//  FocusBar
//
//  Created by Codex on 12/26/25.
//

import AppKit
import SwiftUI
import SwiftData

@MainActor
final class StatusPanelController: NSObject {
    private let panel: NSPanel
    private let hostingController: NSHostingController<AnyView>
    private var globalMonitor: Any?
    private var localMonitor: Any?

    init(sessionManager: FocusSessionManager, themeManager: ThemeManager, modelContainer: ModelContainer) {
        panel = StatusPanelController.makePanel()
        let rootView = StatusBarContentView()
            .environmentObject(sessionManager)
            .environmentObject(themeManager)
            .modelContainer(modelContainer)
        hostingController = NSHostingController(rootView: AnyView(rootView))
        super.init()
        panel.contentViewController = hostingController
    }

    func toggle(relativeTo button: NSStatusBarButton) {
        if panel.isVisible {
            close()
        } else {
            show(relativeTo: button)
        }
    }

    func close() {
        guard panel.isVisible else { return }
        stopMonitoringClicks()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            panel.animator().alphaValue = 0
        } completionHandler: {
            self.panel.orderOut(nil)
            self.panel.alphaValue = 1
        }
    }

    private func show(relativeTo button: NSStatusBarButton) {
        positionPanel(below: button)
        NSApp.activate(ignoringOtherApps: true)
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            panel.animator().alphaValue = 1
        }
        startMonitoringClicks()
    }

    private func positionPanel(below button: NSStatusBarButton) {
        guard let screen = button.window?.screen ?? NSScreen.main else { return }
        let buttonFrame = button.window?.convertToScreen(button.bounds) ?? button.frame
        let panelSize = panel.frame.size

        var origin = CGPoint(
            x: buttonFrame.minX - (panelSize.width - buttonFrame.width) / 2,
            y: buttonFrame.minY - panelSize.height - 4
        )

        let screenFrame = screen.visibleFrame
        origin.x = max(screenFrame.minX + 8, min(origin.x, screenFrame.maxX - panelSize.width - 8))
        origin.y = max(screenFrame.minY + 8, origin.y)

        panel.setFrame(CGRect(origin: origin, size: panelSize), display: true)
    }

    private static func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 260),
            styleMask: [.titled, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = true
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = NSColor.windowBackgroundColor
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.collectionBehavior = [.transient, .moveToActiveSpace]
        return panel
    }

    private func startMonitoringClicks() {
        stopMonitoringClicks()
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.close()
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self = self else { return event }
            if let window = event.window, window == self.panel {
                return event
            }
            self.close()
            return event
        }
    }

    private func stopMonitoringClicks() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
    }
}
