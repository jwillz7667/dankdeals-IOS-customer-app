//
//  PaymentMethod.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

struct PaymentMethod: Identifiable, Codable, Hashable {
    let id: String
    let type: PaymentType
    let last4: String?
    let cardBrand: CardBrand?
    let expiryMonth: Int?
    let expiryYear: Int?
    let isDefault: Bool

    var displayName: String {
        switch type {
        case .card:
            if let brand = cardBrand, let last4 = last4 {
                return "\(brand.rawValue.capitalized) •••• \(last4)"
            }
            return "Card"
        case .cash:
            return "Cash"
        case .applePay:
            return "Apple Pay"
        }
    }

    var icon: String {
        switch type {
        case .card:
            return "creditcard.fill"
        case .cash:
            return "dollarsign.circle.fill"
        case .applePay:
            return "applelogo"
        }
    }

    var isExpired: Bool {
        guard let month = expiryMonth, let year = expiryYear else {
            return false
        }

        let calendar = Calendar.current
        let now = Date()
        let currentYear = calendar.component(.year, from: now)
        let currentMonth = calendar.component(.month, from: now)

        if year < currentYear {
            return true
        } else if year == currentYear && month < currentMonth {
            return true
        }

        return false
    }

    var expiryDisplay: String? {
        guard let month = expiryMonth, let year = expiryYear else {
            return nil
        }
        return String(format: "%02d/%02d", month, year % 100)
    }
}

enum PaymentType: String, Codable {
    case card = "card"
    case cash = "cash"
    case applePay = "apple_pay"
}

enum CardBrand: String, Codable {
    case visa = "visa"
    case mastercard = "mastercard"
    case amex = "amex"
    case discover = "discover"
    case unknown = "unknown"
}

// MARK: - Sample Data

extension PaymentMethod {
    static let sample = PaymentMethod(
        id: "1",
        type: .card,
        last4: "4242",
        cardBrand: .visa,
        expiryMonth: 12,
        expiryYear: 2025,
        isDefault: true
    )

    static let cash = PaymentMethod(
        id: "cash",
        type: .cash,
        last4: nil,
        cardBrand: nil,
        expiryMonth: nil,
        expiryYear: nil,
        isDefault: false
    )

    static let applePay = PaymentMethod(
        id: "apple_pay",
        type: .applePay,
        last4: nil,
        cardBrand: nil,
        expiryMonth: nil,
        expiryYear: nil,
        isDefault: false
    )
}
