//
//  ContentView.swift
//  FocusBar
//
//  Created by Yunze Zhao on 12/26/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selection: SidebarDestination = .tasks

    var body: some View {
        NavigationSplitView {
            List {
                ForEach(SidebarDestination.allCases) { destination in
                    SidebarButton(
                        destination: destination,
                        isSelected: selection == destination
                    ) {
                        selection = destination
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            switch selection {
            case .tasks:
                TaskManagementView()
            case .summary:
                SummaryView()
            case .settings:
                SettingsView()
            }
        }
    }
}

private enum SidebarDestination: String, CaseIterable, Identifiable {
    case tasks
    case summary
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tasks: return "Tasks"
        case .summary: return "Summary"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .tasks: return "checklist"
        case .summary: return "chart.bar.xaxis"
        case .settings: return "gearshape"
        }
    }
}

private struct TaskManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var sessionManager: FocusSessionManager
    @EnvironmentObject private var themeManager: ThemeManager
    @Query(sort: \FocusTask.createdAt, order: .forward) private var tasks: [FocusTask]

    @State private var editorConfig: TaskEditorConfig?

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            header
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    sectionHeader(title: "Active", buttonTitle: "New Task", systemImage: "plus") {
                        editorConfig = .init(task: nil)
                    }

                    let activeTasks = tasks.filter { !$0.isFinished }
                    if activeTasks.isEmpty {
                        Text("No active tasks yet. Create one to start tracking focus time.")
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 12)
                    } else {
                        ForEach(activeTasks) { task in
                            TaskCardView(
                                task: task,
                                isActive: task.persistentModelID == sessionManager.activeTask?.persistentModelID,
                                onSelect: { sessionManager.selectTask(task) },
                                onEdit: { editorConfig = .init(task: task) },
                                onToggleFinished: { toggleFinished(task) },
                                onDelete: { deleteTask(task) },
                                accentColor: themeManager.secondaryColor
                            )
                        }
                    }

                    let archivedTasks = tasks.filter { $0.isFinished }
                    if !archivedTasks.isEmpty {
                        Divider().padding(.vertical, 4)
                        sectionHeader(title: "Archive", buttonTitle: nil, systemImage: nil, action: nil)
                        ForEach(archivedTasks) { task in
                            TaskCardView(
                                task: task,
                                isActive: false,
                                onSelect: {},
                                onEdit: { editorConfig = .init(task: task) },
                                onToggleFinished: { toggleFinished(task) },
                                onDelete: { deleteTask(task) },
                                accentColor: themeManager.secondaryColor.opacity(0.7)
                            )
                        }
                    }
                }
                .padding(.vertical)
            }
        }
        .padding()
        .sheet(item: $editorConfig) { config in
            TaskEditorSheet(task: config.task) { updatedTask in
                if sessionManager.activeTask == nil, !updatedTask.isFinished {
                    sessionManager.selectTask(updatedTask)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tasks")
                .font(.largeTitle).bold()
            Text("Manage the focus sessions you want to track.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func deleteTask(_ task: FocusTask) {
        if sessionManager.activeTask?.persistentModelID == task.persistentModelID {
            sessionManager.selectTask(nil)
        }
        modelContext.delete(task)
    }

    private func toggleFinished(_ task: FocusTask) {
        task.isFinished.toggle()
        if task.isFinished,
           sessionManager.activeTask?.persistentModelID == task.persistentModelID {
            sessionManager.selectTask(nil)
        }
    }

    private func sectionHeader(title: String, buttonTitle: String?, systemImage: String?, action: (() -> Void)?) -> some View {
        HStack {
            Text(title.uppercased())
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            if let buttonTitle, let systemImage, let action {
                Button(action: action) {
                    Label(buttonTitle, systemImage: systemImage)
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

private struct SummaryView: View {
    @Query(sort: \FocusTask.createdAt, order: .forward) private var tasks: [FocusTask]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Summary")
                .font(.largeTitle).bold()

            if tasks.isEmpty {
                Text("Start tracking focus sessions to see your progress.")
                    .foregroundStyle(.secondary)
            } else {
                summaryStats
            }

            Spacer()
        }
        .padding()
    }

    private var summaryStats: some View {
        VStack(alignment: .leading, spacing: 12) {
            let totalTime = tasks.reduce(0) { $0 + $1.totalFocusSeconds }
            Text("Total Focus Time: \(totalTime.formattedFocusTime)")
                .font(.title2)

            Text("By Task")
                .font(.headline)

            ForEach(tasks) { task in
                HStack {
                    Text(task.name)
                    Spacer()
                    Text(task.totalFocusSeconds.formattedFocusTime)
                        .foregroundStyle(.secondary)
                }
                Divider()
            }
        }
    }
}

private struct SettingsView: View {
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var sessionManager: FocusSessionManager
    @State private var showDeleteConfirmation = false

    var body: some View {
        Form {
            Section("Appearance") {
                Toggle("Dark appearance", isOn: $themeManager.preferDarkAppearance)
                ColorPicker("Secondary color", selection: Binding(
                    get: { themeManager.secondaryColor },
                    set: { themeManager.updateSecondaryColor($0) }
                ))
                Text("Used to style cards, buttons, and highlights.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Danger Zone") {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Text("Delete All Data")
                }
                .confirmationDialog(
                    "Delete all tasks?",
                    isPresented: $showDeleteConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Delete", role: .destructive, action: deleteAllData)
                    Button("Cancel", role: .cancel) { showDeleteConfirmation = false }
                } message: {
                    Text("This removes every task and resets the timer. This cannot be undone.")
                }
            }
        }
        .frame(minWidth: 360)
        .navigationTitle("Settings")
    }

    private func deleteAllData() {
        try? modelContext.delete(model: FocusTask.self)
        sessionManager.selectTask(nil)
        sessionManager.resetSession()
    }
}

private extension TimeInterval {
    var formattedFocusTime: String {
        let totalSeconds = Int(self)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: FocusTask.self, inMemory: true)
        .environmentObject(FocusSessionManager())
        .environmentObject(ThemeManager())
}

private struct SidebarButton: View {
    let destination: SidebarDestination
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(destination.title, systemImage: destination.systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : .clear)
        )
    }
}

private struct TaskCardView: View {
    @Bindable var task: FocusTask
    let isActive: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onToggleFinished: () -> Void
    let onDelete: () -> Void
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(task.name)
                            .font(.title3).bold()
                        if isActive {
                            Text("Active")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.2), in: Capsule())
                        }
                    }
                    if let details = task.details, !details.isEmpty {
                        Text(details)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                HStack(spacing: 8) {
                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.borderless)
                    Button(action: onToggleFinished) {
                        Image(systemName: task.isFinished ? "arrow.uturn.backward" : "archivebox")
                    }
                    .buttonStyle(.borderless)
                    Button(role: .destructive, action: onDelete) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }

            HStack {
                Label(task.totalFocusSeconds.formattedFocusTime, systemImage: "clock")
                    .font(.callout)
                Spacer()
                if !task.isFinished {
                    Button(action: onSelect) {
                        Text(isActive ? "Selected" : "Make Active")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isActive)
                } else {
                    Text("Archived")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .windowBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(accentColor.opacity(isActive ? 1 : 0.5), lineWidth: 1.5)
                )
                .shadow(color: accentColor.opacity(0.1), radius: 6, x: 0, y: 3)
        )
    }
}

private struct TaskEditorConfig: Identifiable {
    let id = UUID()
    let task: FocusTask?
}

private struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let task: FocusTask?
    let onSave: (FocusTask) -> Void

    @State private var name: String
    @State private var details: String
    @State private var isFinished: Bool

    init(task: FocusTask?, onSave: @escaping (FocusTask) -> Void) {
        self.task = task
        self.onSave = onSave
        _name = State(initialValue: task?.name ?? "")
        _details = State(initialValue: task?.details ?? "")
        _isFinished = State(initialValue: task?.isFinished ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(task == nil ? "New Task" : "Edit Task")
                .font(.title2).bold()

            TextField("Task name", text: $name)
                .textFieldStyle(.roundedBorder)

            TextField("Description (optional)", text: $details, axis: .vertical)
                .textFieldStyle(.roundedBorder)

            Toggle("Mark as finished", isOn: $isFinished)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 360)
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        if let task {
            task.name = trimmedName
            task.details = details.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : details
            task.isFinished = isFinished
            onSave(task)
        } else {
            let newTask = FocusTask(
                name: trimmedName,
                details: details.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : details,
                isFinished: isFinished
            )
            modelContext.insert(newTask)
            onSave(newTask)
        }
        dismiss()
    }
}
