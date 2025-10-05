//
//  Color+Theme.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

extension Color {
    // MARK: - Primary Brand Colors

    static let dankPrimary = Color("BrandPrimary", bundle: nil) // Cannabis green: #4CAF50
    static let dankSecondary = Color("BrandSecondary", bundle: nil) // Dark green: #2E7D32
    static let dankAccent = Color("BrandAccent", bundle: nil) // Gold/Yellow: #FFC107

    // MARK: - Semantic Colors

    static let success = Color.green
    static let warning = Color.orange
    static let error = Color.red
    static let info = Color.blue

    // MARK: - UI Colors (Adaptive for Light/Dark Mode)

    static let background = Color(uiColor: .systemBackground)
    static let secondaryBackground = Color(uiColor: .secondarySystemBackground)
    static let tertiaryBackground = Color(uiColor: .tertiarySystemBackground)
    static let cardBackground = Color(uiColor: .secondarySystemBackground)

    // MARK: - Text Colors

    static let primaryText = Color.primary
    static let secondaryText = Color.secondary
    static let tertiaryText = Color(uiColor: .tertiaryLabel)

    // MARK: - Divider & Border

    static let divider = Color(uiColor: .separator)
    static let border = Color(uiColor: .separator)

    // MARK: - Status Colors

    static let orderPending = Color.orange
    static let orderConfirmed = Color.blue
    static let orderInTransit = Color.purple
    static let orderDelivered = Color.green
    static let orderCancelled = Color.red

    // MARK: - Category Colors

    static let categoryFlower = Color.green
    static let categoryEdibles = Color.orange
    static let categoryVapes = Color.purple
    static let categoryConcentrates = Color.blue
    static let categoryTopicals = Color.pink
    static let categoryAccessories = Color.gray

    // MARK: - Helper Methods

    static func categoryColor(for category: ProductCategory) -> Color {
        switch category {
        case .flower: return .categoryFlower
        case .edibles: return .categoryEdibles
        case .vapes: return .categoryVapes
        case .concentrates: return .categoryConcentrates
        case .topicals: return .categoryTopicals
        case .accessories: return .categoryAccessories
        case .prerolls: return .green
        case .tinctures: return .blue
        }
    }

    static func statusColor(for status: OrderStatus) -> Color {
        switch status {
        case .pending: return .orderPending
        case .confirmed, .preparing, .readyForPickup: return .orderConfirmed
        case .pickedUp, .inTransit, .nearby, .arrived: return .orderInTransit
        case .delivered: return .orderDelivered
        case .cancelled: return .orderCancelled
        }
    }
}

// MARK: - Hex Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
