//
//  StatusBarController.swift
//  FocusBar
//
//  Created by Codex on 12/26/25.
//

import AppKit
import SwiftUI
import SwiftData
import Combine

@MainActor
final class StatusBarController: NSObject {
    private let statusItem: NSStatusItem
    private let panelController: StatusPanelController
    private let sessionManager: FocusSessionManager
    private var cancellables = Set<AnyCancellable>()

    init(sessionManager: FocusSessionManager, themeManager: ThemeManager, modelContainer: ModelContainer) {
        self.sessionManager = sessionManager
        self.panelController = StatusPanelController(
            sessionManager: sessionManager,
            themeManager: themeManager,
            modelContainer: modelContainer
        )
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        configureStatusButton()
        observeSession()
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePanel(_:))
        updateButtonImage(isRunning: sessionManager.isRunning)
    }

    private func observeSession() {
        sessionManager.$isRunning
            .receive(on: RunLoop.main)
            .sink { [weak self] isRunning in
                self?.updateButtonImage(isRunning: isRunning)
            }
            .store(in: &cancellables)
    }

    private func updateButtonImage(isRunning: Bool) {
        let symbolName = isRunning ? "pause.circle" : "play.circle"
        statusItem.button?.image = NSImage(
            systemSymbolName: symbolName,
            accessibilityDescription: "FocusBar"
        )
    }

    @objc
    private func togglePanel(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }
        panelController.toggle(relativeTo: button)
    }
}
