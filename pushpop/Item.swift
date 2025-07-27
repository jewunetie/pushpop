//
//  Item.swift
//  pushpop
//
//  Created by Jhonatan Ewunetie on 7/27/25.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
