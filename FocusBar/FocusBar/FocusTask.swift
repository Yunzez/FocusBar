//
//  FocusTask.swift
//  FocusBar
//
//  Created by Codex on 12/26/25.
//

import Foundation
import SwiftData

@Model
final class FocusTask {
    @Attribute(.unique) var id: UUID
    var name: String
    var details: String?
    var createdAt: Date
    var totalFocusSeconds: TimeInterval
    var isFinished: Bool

    init(
        id: UUID = UUID(),
        name: String,
        details: String? = nil,
        createdAt: Date = .now,
        totalFocusSeconds: TimeInterval = 0,
        isFinished: Bool = false
    ) {
        self.id = id
        self.name = name
        self.details = details
        self.createdAt = createdAt
        self.totalFocusSeconds = totalFocusSeconds
        self.isFinished = isFinished
    }
}
