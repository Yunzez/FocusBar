//
//  FocusSessionManager.swift
//  FocusBar
//
//  Created by Codex on 12/26/25.
//

import Foundation
import SwiftData

@MainActor
final class FocusSessionManager: ObservableObject {
    @Published private(set) var activeTask: FocusTask?
    @Published private(set) var elapsedTime: TimeInterval = 0
    @Published private(set) var isRunning = false

    private var timer: Timer?
    private var startDate: Date?

    private var baseElapsedTime: TimeInterval {
        activeTask?.totalFocusSeconds ?? 0
    }

    var formattedElapsedTime: String {
        (baseElapsedTime + elapsedTime).formattedAsClock
    }

    var taskDisplayName: String {
        activeTask?.name ?? "No Task Selected"
    }

    func selectTask(_ task: FocusTask?) {
        guard activeTask?.persistentModelID != task?.persistentModelID else { return }

        let wasRunning = isRunning
        commitElapsedTime()
        timer?.invalidate()
        startDate = nil

        if task == nil {
            activeTask = nil
            if wasRunning {
                isRunning = false
            }
            return
        }

        activeTask = task
        if wasRunning {
            startTimer()
        } else {
            elapsedTime = 0
        }
    }

    func toggle() {
        isRunning ? stop() : start()
    }

    func start() {
        guard !isRunning, activeTask != nil else { return }
        isRunning = true
        startTimer()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        timer?.invalidate()
        timer = nil
        startDate = nil
        commitElapsedTime()
    }

    func resetSession() {
        timer?.invalidate()
        timer = nil
        startDate = nil
        elapsedTime = 0
        isRunning = false
    }

    private func startTimer() {
        startDate = Date()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.updateElapsedTime()
            }
        }
    }

    private func updateElapsedTime() {
        guard let startDate else { return }
        elapsedTime = Date().timeIntervalSince(startDate)
    }

    private func commitElapsedTime() {
        guard let activeTask, elapsedTime > 0 else {
            elapsedTime = 0
            return
        }
        activeTask.totalFocusSeconds += elapsedTime
        elapsedTime = 0
    }
}

private extension TimeInterval {
    var formattedAsClock: String {
        let totalSeconds = Int(self.rounded())
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
