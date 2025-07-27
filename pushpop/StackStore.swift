import Foundation
import SwiftData
import SwiftUI

@MainActor
final class StackStore: ObservableObject {
    @Published private(set) var tasks: [TaskItem] = []
    
    private let context: ModelContext
    
    init(context: ModelContext) {
        self.context = context
        refreshTasks()
    }
    
    // MARK: - Public API
    func push(_ title: String) {
        withAnimation {
            let nextOrder = (tasks.max(by: { $0.order < $1.order })?.order ?? -1) + 1
            let newTask = TaskItem(title: title, order: nextOrder)
            context.insert(newTask)
            refreshTasks()
        }
    }
    
    @discardableResult
    func pop() -> TaskItem? {
        guard let top = tasks.sorted(by: { $0.order > $1.order }).first else { return nil }
        withAnimation {
            top.completedAt = .now
            refreshTasks()
        }
        return top
    }
    
    func moveToTop(_ task: TaskItem) {
        withAnimation {
            let maxOrder = (tasks.max(by: { $0.order < $1.order })?.order ?? 0)
            task.order = maxOrder + 1
            refreshTasks()
        }
    }
    
    func peekAll() -> [TaskItem] {
        tasks.sorted(by: { $0.order > $1.order })
    }
    
    // Drag-and-drop reorder support
    func reorder(from source: Int, to destination: Int) {
        var current = peekAll()
        guard source != destination,
              source >= 0, source < current.count,
              destination >= 0, destination < current.count else { return }
        let movedItem = current.remove(at: source)
        current.insert(movedItem, at: destination)
        // Update order values
        for (idx, task) in current.enumerated() {
            task.order = current.count - idx // keep highest order at top
        }
        refreshTasks()
    }
    
    func search(_ query: String) -> [TaskItem] {
        tasks.filter { $0.title.localizedCaseInsensitiveContains(query) }
            .sorted(by: { $0.order > $1.order })
    }
    
    // MARK: - Private Helpers
    private func refreshTasks() {
        do {
            let descriptor = FetchDescriptor<TaskItem>(
                predicate: #Predicate { $0.completedAt == nil },
                sortBy: [SortDescriptor(\TaskItem.order, order: .reverse)]
            )
            tasks = try context.fetch(descriptor)
        } catch {
            print("Failed to fetch tasks: \(error)")
            tasks = []
        }
    }
} 