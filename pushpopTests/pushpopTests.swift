//
//  pushpopTests.swift
//  pushpopTests
//
//  Created by Jhonatan Ewunetie on 7/27/25.
//

import XCTest
import SwiftData
@testable import pushpop

final class PushpopUnitTests: XCTestCase {
    func testPushAndPop() throws {
        let container = try ModelContainer(for: [TaskItem.self], configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        let store = StackStore(context: container.mainContext)
        XCTAssertTrue(store.tasks.isEmpty)
        store.push("Test Task")
        XCTAssertEqual(store.tasks.count, 1)
        let popped = store.pop()
        XCTAssertEqual(popped?.title, "Test Task")
        XCTAssertTrue(store.tasks.isEmpty)
    }
}
