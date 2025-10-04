//
//  Item.swift
//  DankDealsCustomer
//
//  Created by Justin Williams on 10/4/25.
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
