//
//  pushpopApp.swift
//  pushpop
//
//  Created by Jhonatan Ewunetie on 7/27/25.
//

import SwiftUI
import SwiftData
import AppKit

@main
struct PushpopApp: App {
    // MARK: - SwiftData Container
    private static let sharedContainer: ModelContainer = {
        let schema = Schema([TaskItem.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Unable to create ModelContainer: \(error)")
        }
    }()
    
    // MARK: - Stores
    @StateObject private var stackStore: StackStore
    private let modelContainer: ModelContainer
    
    // MARK: - Menubar Delegate
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    
    init() {
        let container = Self.sharedContainer
        modelContainer = container
        
        let storeInstance = StackStore(context: container.mainContext)
        _stackStore = StateObject(wrappedValue: storeInstance)
        
        // wire it to the delegate (App and delegate are both MainActor)
        appDelegate.store = storeInstance
    }
    
    var body: some Scene {
        WindowGroup(id: "PushpopWindow") {
            ContentView()
                .environmentObject(stackStore)
                .background(.clear)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .modelContainer(modelContainer)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Push") { appDelegate.pushAction() }
                    .keyboardShortcut("p", modifiers: .command)
                Button("Pop") { appDelegate.popAction() }
                    .keyboardShortcut("o", modifiers: .command)
                Button("Peek") { appDelegate.peekAction() }
                    .keyboardShortcut("k", modifiers: .command)
                Button("Search") { appDelegate.searchAction() }
                    .keyboardShortcut("f", modifiers: .command)
                Button("History") { appDelegate.historyAction() }
                    .keyboardShortcut("h", modifiers: .command)
                Button("Toggle Window") { appDelegate.toggleWindow() }
                    .keyboardShortcut("t", modifiers: .command)
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    weak var store: StackStore?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        configureInitialWindow()
    }
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "square.stack", accessibilityDescription: "pushpop")
            button.action = #selector(statusItemTapped)
            button.target = self
        }
    }
    
    private func configureInitialWindow() {
        DispatchQueue.main.async { [weak self] in
            if let window = self?.existingWindow() {
                self?.configureWindow(window)
                window.orderOut(nil) // Start hidden
            }
        }
    }
    
    @objc private func statusItemTapped() {
        toggleWindow()
    }
    
    func toggleWindow() {
        if let window = existingWindow() {
            if window.isVisible {
                window.orderOut(nil)
            } else {
                configureWindow(window)
                window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
            }
        } else {
            // Create window first time
            NSApp.sendAction(Selector(("newDocument:")), to: nil, from: nil)
            DispatchQueue.main.async { [weak self] in
                if let window = self?.existingWindow() {
                    self?.configureWindow(window)
                }
            }
        }
    }
    
    private func existingWindow() -> NSWindow? {
        NSApp.windows.first { $0.identifier?.rawValue == "PushpopWindow" }
    }
    
    private func configureWindow(_ window: NSWindow) {
        // Remove all window controls and borders
        window.styleMask = [.borderless]
        window.level = .floating
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]
        
        // Position at top-right
        positionWindowTopRight(window)
    }
    
    /// Positions the given window at the top-right of the main screen, just under the menu bar.
    private func positionWindowTopRight(_ window: NSWindow) {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame // excludes the menu bar & dock
        let newOrigin = NSPoint(x: visible.maxX - window.frame.width - 12,
                                y: visible.maxY - window.frame.height - 12)
        window.setFrameOrigin(newOrigin)
    }
    
    // MARK: - Global Shortcut Actions
    func pushAction() {
        let title = NSPasteboard.general.string(forType: .string) ?? "New Task"
        store?.push(title)
    }
    func popAction() {
        _ = store?.pop()
    }
    func peekAction() {
        // handled via UI toggle (⌘K), but keep for completeness
    }
    func searchAction() {
        NSApp.activate(ignoringOtherApps: true)
    }
    func historyAction() {
        // same as toggle
    }
}
