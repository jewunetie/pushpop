//
//  ContentView.swift
//  pushpop
//
//  Created by Jhonatan Ewunetie on 7/27/25.
//

import SwiftUI
import SwiftData

// MARK: - Layout Constants
private struct LayoutConstants {
    static let windowWidth: CGFloat = 280
    static let compactHeight: CGFloat = 120
    static let expandedHeight: CGFloat = 300
    static let expandedCarouselHeight: CGFloat = 200
    static let compactCarouselHeight: CGFloat = 60
    
    static let mainSpacing: CGFloat = 4
    static let inputHorizontalSpacing: CGFloat = 8
    static let cardVerticalSpacing: CGFloat = 8
    static let emptyStateSpacing: CGFloat = 8
    
    static let inputHorizontalPadding: CGFloat = 12
    static let inputVerticalPadding: CGFloat = 8
    static let inputCornerRadius: CGFloat = 8
    
    static let toggleButtonSize: CGFloat = 28
    static let toggleButtonFontSize: CGFloat = 12
    
    static let containerHorizontalPadding: CGFloat = 16
    static let containerTopPadding: CGFloat = 20
    static let carouselTopPadding: CGFloat = 12
    static let spacerMinLength: CGFloat = 16
    
    static let emptyStateHeight: CGFloat = 60
    static let emptyStateVerticalPadding: CGFloat = 20
    static let emptyStateIconSize: CGFloat = 24
    
    static let stackCardVerticalOffset: CGFloat = 4
    static let stackCardScaleReduction: CGFloat = 0.02
    static let stackCardOpacityReduction: Double = 0.1
    static let stackCardBaseScale: CGFloat = 0.96
    static let stackCardBaseOpacity: Double = 0.7
    
    static let swipeThreshold: CGFloat = 50
    static let stackCardsLimit = 3
    
    static let expandedViewVerticalPadding: CGFloat = 4
    static let focusDelay: TimeInterval = 0.1
}

private struct AnimationConstants {
    static let springResponse: CGFloat = 0.4
    static let springDamping: CGFloat = 0.8
    static let cardSpringResponse: CGFloat = 0.3
    static let cardSpringDamping: CGFloat = 0.7
}

struct ContentView: View {
    @EnvironmentObject private var store: StackStore
    @State private var newTitle: String = ""
    @FocusState private var isInputFocused: Bool
    @State private var isExpanded = false
    @State private var selectedTaskIndex = 0
    
    var body: some View {
        VStack(spacing: LayoutConstants.mainSpacing) {
            // Input field with toggle arrow
            HStack(spacing: LayoutConstants.inputHorizontalSpacing) {
                TextField("New task", text: $newTitle)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, LayoutConstants.inputHorizontalPadding)
                    .padding(.vertical, LayoutConstants.inputVerticalPadding)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: LayoutConstants.inputCornerRadius))
                    .accessibilityLabel("Task title input")
                    .focused($isInputFocused)
                    .onSubmit(pushTask)
                    .onAppear { 
                        DispatchQueue.main.asyncAfter(deadline: .now() + LayoutConstants.focusDelay) {
                            isInputFocused = true
                        }
                    }
                
                Button {
                    withAnimation(.spring(response: AnimationConstants.springResponse, dampingFraction: AnimationConstants.springDamping)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.primary)
                        .font(.system(size: LayoutConstants.toggleButtonFontSize, weight: .semibold))
                        .frame(width: LayoutConstants.toggleButtonSize, height: LayoutConstants.toggleButtonSize)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Collapse stack" : "Expand stack")
                .keyboardShortcut("k", modifiers: .command)
            }
            .padding(.horizontal, LayoutConstants.containerHorizontalPadding)
            .padding(.top, LayoutConstants.containerTopPadding)
            
            // Stack carousel view
            if store.tasks.isEmpty {
                // Empty state
                VStack(spacing: LayoutConstants.emptyStateSpacing) {
                    Image(systemName: "square.stack")
                        .font(.system(size: LayoutConstants.emptyStateIconSize, weight: .light))
                        .foregroundColor(.secondary)
                    Text("No tasks")
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                .frame(height: LayoutConstants.emptyStateHeight)
                .padding(.vertical, LayoutConstants.emptyStateVerticalPadding)
            } else {
                // Carousel stack view
                StackCarouselView(
                    tasks: store.tasks.sorted(by: { $0.order > $1.order }),
                    selectedIndex: $selectedTaskIndex,
                    isExpanded: isExpanded,
                    onClose: { task in
                        store.complete(task)
                    },
                    onCommit: { task, newTitle in
                        if !newTitle.isEmpty { task.title = newTitle }
                    }
                )
                .padding(.horizontal, LayoutConstants.containerHorizontalPadding)
                .padding(.top, LayoutConstants.carouselTopPadding)
            }
            
            Spacer(minLength: LayoutConstants.spacerMinLength)
        }
        .frame(width: LayoutConstants.windowWidth)
        .frame(height: isExpanded ? LayoutConstants.expandedHeight : LayoutConstants.compactHeight)
        .background(.clear) // Transparent background for floating effect
        .onChange(of: store.tasks.count) { _, _ in
            selectedTaskIndex = 0
        }
    }
    
    private func pushTask() {
        guard !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.push(newTitle)
        newTitle = ""
        selectedTaskIndex = 0
        // Keep focus on input field
        isInputFocused = true
    }
}

struct StackCarouselView: View {
    let tasks: [TaskItem]
    @Binding var selectedIndex: Int
    let isExpanded: Bool
    let onClose: (TaskItem) -> Void
    let onCommit: (TaskItem, String) -> Void
    
    private var indexedTasks: [(Int, TaskItem)] {
        Array(tasks.enumerated())
    }
    
    private var stackTasks: [(Int, TaskItem)] {
        Array(tasks.prefix(LayoutConstants.stackCardsLimit).enumerated().reversed())
    }
    
    var body: some View {
        GeometryReader { geometry in
            if isExpanded {
                expandedView
            } else {
                compactCarouselView
            }
        }
        .frame(height: isExpanded ? LayoutConstants.expandedCarouselHeight : LayoutConstants.compactCarouselHeight)
        .gesture(swipeGesture)
    }
    
    private var expandedView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: LayoutConstants.cardVerticalSpacing) {
                    ForEach(indexedTasks, id: \.1.id) { index, task in
                        TaskCardView(
                            task: task,
                            onClose: { onClose(task) },
                            onCommit: { newTitle in onCommit(task, newTitle) }
                        )
                        .id(index)
                        .scaleEffect(selectedIndex == index ? 1.0 : 0.95)
                        .animation(.spring(response: AnimationConstants.cardSpringResponse, dampingFraction: AnimationConstants.cardSpringDamping), value: selectedIndex)
                    }
                }
                .padding(.vertical, LayoutConstants.expandedViewVerticalPadding)
            }
            .onAppear {
                proxy.scrollTo(selectedIndex, anchor: .top)
            }
            .onChange(of: selectedIndex) { _, newIndex in
                withAnimation(.spring(response: AnimationConstants.cardSpringResponse, dampingFraction: AnimationConstants.cardSpringDamping)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }
    
    private var compactCarouselView: some View {
        ZStack {
            // Show only the selected task as the main card
            if selectedIndex < tasks.count {
                TaskCardView(
                    task: tasks[selectedIndex],
                    isInStack: false,
                    onClose: { onClose(tasks[selectedIndex]) },
                    onCommit: { newTitle in onCommit(tasks[selectedIndex], newTitle) }
                )
                .zIndex(10)
                
                // Show subtle indicators for adjacent tasks
                ForEach(0..<min(3, tasks.count), id: \.self) { relativeIndex in
                    let taskIndex = selectedIndex + relativeIndex + 1
                    if taskIndex < tasks.count {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                            .frame(height: 40)
                            .opacity(0.3 - Double(relativeIndex) * 0.1)
                            .scaleEffect(0.9 - CGFloat(relativeIndex) * 0.05)
                            .offset(y: CGFloat(relativeIndex + 1) * 6)
                            .zIndex(Double(9 - relativeIndex))
                    }
                }
            }
        }
        .animation(.spring(response: AnimationConstants.cardSpringResponse, dampingFraction: AnimationConstants.cardSpringDamping), value: selectedIndex)
    }
    
    private var swipeGesture: some Gesture {
        DragGesture()
            .onEnded { value in
                if value.translation.width > LayoutConstants.swipeThreshold && selectedIndex > 0 {
                    withAnimation(.spring(response: AnimationConstants.cardSpringResponse, dampingFraction: AnimationConstants.cardSpringDamping)) {
                        selectedIndex -= 1
                    }
                } else if value.translation.width < -LayoutConstants.swipeThreshold && selectedIndex < tasks.count - 1 {
                    withAnimation(.spring(response: AnimationConstants.cardSpringResponse, dampingFraction: AnimationConstants.cardSpringDamping)) {
                        selectedIndex += 1
                    }
                }
            }
    }
}

#Preview {
    let schema = Schema([TaskItem.self])
    let container = try! ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    let store = StackStore(context: container.mainContext)
    
    // Add some sample tasks
    store.push("Design the new app interface")
    store.push("Review pull requests")
    store.push("Update documentation")
    
    return ContentView()
        .modelContainer(container)
        .environmentObject(store)
        .frame(width: LayoutConstants.windowWidth, height: LayoutConstants.expandedHeight)
        .background(.regularMaterial)
}
