//
//  ContentView.swift
//  pushpop
//
//  Created by Jhonatan Ewunetie on 7/27/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @EnvironmentObject private var store: StackStore
    @State private var newTitle: String = ""
    @FocusState private var isInputFocused: Bool
    @State private var isExpanded = false
    
    var body: some View {
        VStack(spacing: 8) {
            // Input field only (no push button)
            TextField("New task", text: $newTitle)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Task title input")
                .focused($isInputFocused)
                .onSubmit(pushTask)
                .onAppear { isInputFocused = true }
            
            // Top card or empty state
            if let topTask = store.tasks.sorted(by: { $0.order > $1.order }).first {
                HStack {
                    TaskCardView(task: topTask)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .move(edge: .bottom).combined(with: .opacity)
                        ))
                    
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isExpanded ? "Collapse stack" : "Expand stack")
                }
            } else {
                Text("No tasks")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            }
            
            // Expanded list
            if isExpanded && !store.tasks.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(store.tasks.sorted(by: { $0.order > $1.order })) { task in
                            TaskCardView(task: task)
                                .onTapGesture {
                                    store.moveToTop(task)
                                    withAnimation {
                                        isExpanded = false
                                    }
                                }
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .frame(maxHeight: 200)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(12)
        .frame(width: 280)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
    
    private func pushTask() {
        guard !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.push(newTitle)
        newTitle = ""
    }
}

#Preview {
    let schema = Schema([TaskItem.self])
    let container = try! ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    let store = StackStore(context: container.mainContext)
    
    ContentView()
        .modelContainer(container)
        .environmentObject(store)
}
