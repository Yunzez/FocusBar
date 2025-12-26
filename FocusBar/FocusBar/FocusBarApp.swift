//
//  FocusBarApp.swift
//  FocusBar
//
//  Created by Yunze Zhao on 12/26/25.
//

import SwiftUI
import SwiftData
import AppKit

@main
struct FocusBarApp: App {
    @NSApplicationDelegateAdaptor(FocusBarAppDelegate.self) private var appDelegate
    @StateObject private var sessionManager: FocusSessionManager
    @StateObject private var themeManager: ThemeManager
    let sharedModelContainer: ModelContainer

    init() {
        let manager = FocusSessionManager()
        let theme = ThemeManager()
        _sessionManager = StateObject(wrappedValue: manager)
        _themeManager = StateObject(wrappedValue: theme)
        sharedModelContainer = FocusBarApp.makeModelContainer()
        appDelegate.configureDependencies(
            sessionManager: manager,
            themeManager: theme,
            modelContainer: sharedModelContainer
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(sessionManager)
                .environmentObject(themeManager)
                .environment(\.colorScheme, themeManager.preferDarkAppearance ? .dark : .light)
        }
        .modelContainer(sharedModelContainer)
    }
}

private extension FocusBarApp {
    static func makeModelContainer() -> ModelContainer {
        let schema = Schema([
            FocusTask.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }
}

final class FocusBarAppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var sessionManager: FocusSessionManager?
    private var themeManager: ThemeManager?
    private var modelContainer: ModelContainer?

    func configureDependencies(
        sessionManager: FocusSessionManager,
        themeManager: ThemeManager,
        modelContainer: ModelContainer
    ) {
        self.sessionManager = sessionManager
        self.themeManager = themeManager
        self.modelContainer = modelContainer
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let sessionManager, let themeManager, let modelContainer else {
            assertionFailure("Dependencies missing for FocusBarAppDelegate")
            return
        }

        statusBarController = StatusBarController(
            sessionManager: sessionManager,
            themeManager: themeManager,
            modelContainer: modelContainer
        )
    }
}
