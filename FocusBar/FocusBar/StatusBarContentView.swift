//
//  StatusBarContentView.swift
//  FocusBar
//
//  Created by Codex on 12/26/25.
//

import SwiftUI
import SwiftData
import AppKit

struct StatusBarContentView: View {
    @EnvironmentObject private var sessionManager: FocusSessionManager
    @EnvironmentObject private var themeManager: ThemeManager
    @Query(sort: \FocusTask.createdAt, order: .forward) private var tasks: [FocusTask]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            taskSection
            timerSection
            controlSection
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 300)
        .onAppear(perform: syncSelection)
        .onChange(of: tasks.map(\.persistentModelID)) { _ in
            syncSelection()
        }
    }

    private var taskSection: some View {
        let activeTasks = tasks.filter { !$0.isFinished }

        return VStack(alignment: .leading, spacing: 8) {
            Text("Task")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                if activeTasks.isEmpty {
                    Text("No active tasks")
                        .foregroundStyle(.secondary)
                    Spacer()
                } else {
                    Picker("Task", selection: bindingForSelection(in: activeTasks)) {
                        Text("Select a task").tag(Optional<PersistentIdentifier>.none)
                        ForEach(activeTasks) { task in
                            Text(task.name)
                                .tag(Optional(task.persistentModelID))
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }

                Button(action: openTaskManager) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(themeManager.secondaryColor)
                }
                .buttonStyle(.plain)
                .help("Open FocusBar to manage tasks")
            }
        }
    }

    private var timerSection: some View {
        HStack {
            Text(sessionManager.formattedElapsedTime)
                .font(.system(size: 36, weight: .medium, design: .monospaced))
            Spacer()
            Button(action: sessionManager.toggle) {
                Image(systemName: sessionManager.isRunning ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(themeManager.secondaryColor)
            }
            .buttonStyle(.plain)
            .disabled(sessionManager.activeTask == nil)
        }
    }

    private var controlSection: some View {
        Group {
            if sessionManager.activeTask == nil {
                Text("Select or add a task to begin tracking.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var footer: some View {
        HStack {
            Button("Open App") {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first?.makeKeyAndOrderFront(nil)
            }

            Spacer()

            Button("Quit") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    private func syncSelection() {
        let activeTasks = tasks.filter { !$0.isFinished }

        guard !activeTasks.isEmpty else {
            sessionManager.selectTask(nil)
            return
        }

        if let active = sessionManager.activeTask,
           activeTasks.contains(where: { $0.persistentModelID == active.persistentModelID }) {
            return
        }

        sessionManager.selectTask(activeTasks.first)
    }

    private func bindingForSelection(in activeTasks: [FocusTask]) -> Binding<PersistentIdentifier?> {
        Binding(
            get: {
                sessionManager.activeTask?.persistentModelID
            },
            set: { newValue in
                let task = activeTasks.first { $0.persistentModelID == newValue }
                sessionManager.selectTask(task)
            }
        )
    }

    private func openTaskManager() {
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first {
            window.makeKeyAndOrderFront(nil)
        }
    }
}

#Preview {
    StatusBarContentView()
        .environmentObject(FocusSessionManager())
        .environmentObject(ThemeManager())
        .modelContainer(for: FocusTask.self, inMemory: true)
}
