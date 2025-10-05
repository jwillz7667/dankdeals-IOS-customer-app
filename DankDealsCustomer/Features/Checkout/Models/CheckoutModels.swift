//
//  CheckoutModels.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import Foundation

enum CheckoutStep: Int, CaseIterable {
    case address = 0
    case deliveryTime = 1
    case payment = 2
    case review = 3

    var title: String {
        switch self {
        case .address: return "Delivery Address"
        case .deliveryTime: return "Delivery Time"
        case .payment: return "Payment"
        case .review: return "Review Order"
        }
    }

    var icon: String {
        switch self {
        case .address: return "location.fill"
        case .deliveryTime: return "clock.fill"
        case .payment: return "creditcard.fill"
        case .review: return "checkmark.circle.fill"
        }
    }
}

enum DeliveryType: String, Codable {
    case asap = "asap"
    case scheduled = "scheduled"

    var displayName: String {
        switch self {
        case .asap: return "ASAP"
        case .scheduled: return "Scheduled"
        }
    }
}
