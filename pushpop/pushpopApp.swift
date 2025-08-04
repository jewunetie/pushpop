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

        // Inject dependencies into AppDelegate before it sets up the popover
        appDelegate.store = storeInstance
        appDelegate.modelContainer = container
    }
    
    var body: some Scene {
        // Empty scene - we manage UI via status item & popover
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Push") { 
                    let title = NSPasteboard.general.string(forType: .string) ?? "New Task"
                    stackStore.push(title)
                }
                .keyboardShortcut("p", modifiers: .command)
                
                Button("Pop") { 
                    _ = stackStore.pop()
                }
                .keyboardShortcut("o", modifiers: .command)
                
                Button("Peek") { 
                    appDelegate.toggleWindow()
                }
                .keyboardShortcut("k", modifiers: .command)
                
                Button("Toggle Window") { 
                    appDelegate.toggleWindow()
                }
                .keyboardShortcut("t", modifiers: .command)
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    weak var store: StackStore?
    var modelContainer: ModelContainer?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPopover()
        // Hide dock icon to make it a pure menu bar app
        NSApp.setActivationPolicy(.accessory)
    }
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = statusItem?.button else { return }
        button.image = NSImage(systemSymbolName: "square.stack", accessibilityDescription: "pushpop")
        // Receive both left and right clicks
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.action = #selector(statusItemClicked(_:))
        button.target = self
    }
    
    private func setupPopover() {
        popover = NSPopover()
        popover?.behavior = .transient
        popover?.animates = true
        popover?.contentSize = NSSize(width: 300, height: 280)
        if let store, let container = modelContainer {
            let contentView = ContentView()
                .environmentObject(store)
                .modelContainer(container)
            popover?.contentViewController = NSHostingController(rootView: contentView)
        }
    }
    
    @objc private func statusItemClicked(_ sender: Any?) {
        guard let event = NSApp.currentEvent else { return }
        switch event.type {
        case .rightMouseUp:
            showContextMenu(event: event)
        default:
            toggleWindow()
        }
    }
    
    func toggleWindow() {
        guard let popover, let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

            if let window = popover.contentViewController?.view.window {
                window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
                window.level = .statusBar
            }

            NSApp.activate(ignoringOtherApps: true)
        }
    }
    
    private func showContextMenu(event: NSEvent) {
        guard let button = statusItem?.button else { return }
        let menu = buildContextMenu()
        NSMenu.popUpContextMenu(menu, with: event, for: button)
    }
    
    private func buildContextMenu() -> NSMenu {
        let menu = NSMenu()
        // Shortcuts section (disabled items)
        let title = NSMenuItem(title: "Shortcuts", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(makeDisabledItem(title: "Push   ⌘P"))
        menu.addItem(makeDisabledItem(title: "Pop    ⌘O"))
        menu.addItem(makeDisabledItem(title: "Peek   ⌘K"))
        menu.addItem(NSMenuItem.separator())
        let quitItem = NSMenuItem(title: "Quit PushPop", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        return menu
    }
    
    private func makeDisabledItem(title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
    
    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
