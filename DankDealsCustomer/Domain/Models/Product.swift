//
//  Product.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

struct Product: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let description: String
    let brand: String
    let category: ProductCategory
    let strainType: StrainType?
    let thcContent: Double
    let cbdContent: Double
    let basePrice: Double
    let images: [String]
    let rating: Double
    let reviewCount: Int
    let effects: [ProductEffect]
    let dominantTerpenes: [String]?
    let variants: [ProductVariant]
    let dispensary: Dispensary
    let isAvailable: Bool
    let createdAt: Date
    let updatedAt: Date

    var imageURLs: [URL] {
        images.compactMap { URL(string: $0) }
    }

    var primaryImageURL: URL? {
        imageURLs.first
    }
}

enum ProductCategory: String, Codable, CaseIterable {
    case flower = "flower"
    case edibles = "edibles"
    case vapes = "vapes"
    case concentrates = "concentrates"
    case topicals = "topicals"
    case accessories = "accessories"
    case prerolls = "prerolls"
    case tinctures = "tinctures"

    var displayName: String {
        switch self {
        case .flower: return "Flower"
        case .edibles: return "Edibles"
        case .vapes: return "Vapes"
        case .concentrates: return "Concentrates"
        case .topicals: return "Topicals"
        case .accessories: return "Accessories"
        case .prerolls: return "Pre-Rolls"
        case .tinctures: return "Tinctures"
        }
    }

    var icon: String {
        switch self {
        case .flower: return "leaf.fill"
        case .edibles: return "cube.fill"
        case .vapes: return "waveform"
        case .concentrates: return "drop.fill"
        case .topicals: return "sparkles"
        case .accessories: return "bag.fill"
        case .prerolls: return "rectangle.stack.fill"
        case .tinctures: return "eyedropper.full"
        }
    }
}

enum StrainType: String, Codable, CaseIterable {
    case sativa = "sativa"
    case indica = "indica"
    case hybrid = "hybrid"

    var displayName: String {
        rawValue.capitalized
    }

    var description: String {
        switch self {
        case .sativa:
            return "Energizing and uplifting effects"
        case .indica:
            return "Relaxing and calming effects"
        case .hybrid:
            return "Balanced effects"
        }
    }
}

enum ProductEffect: String, Codable, CaseIterable {
    case relaxed = "relaxed"
    case happy = "happy"
    case euphoric = "euphoric"
    case uplifted = "uplifted"
    case creative = "creative"
    case energetic = "energetic"
    case focused = "focused"
    case sleepy = "sleepy"
    case hungry = "hungry"
    case giggly = "giggly"
    case aroused = "aroused"
    case tingly = "tingly"

    var displayName: String {
        rawValue.capitalized
    }

    var icon: String {
        switch self {
        case .relaxed: return "moon.zzz.fill"
        case .happy: return "face.smiling.fill"
        case .euphoric: return "star.fill"
        case .uplifted: return "arrow.up.circle.fill"
        case .creative: return "paintbrush.fill"
        case .energetic: return "bolt.fill"
        case .focused: return "eye.fill"
        case .sleepy: return "bed.double.fill"
        case .hungry: return "fork.knife"
        case .giggly: return "theatermasks.fill"
        case .aroused: return "heart.fill"
        case .tingly: return "sparkles"
        }
    }
}

struct ProductVariant: Identifiable, Codable, Hashable {
    let id: String
    let size: String // e.g., "1g", "3.5g", "7g", "14g", "28g"
    let price: Double
    let discountPercent: Int?
    let stock: Int
    let isAvailable: Bool

    var displayPrice: String {
        if let discount = discountPercent, discount > 0 {
            let originalPrice = price / (1 - Double(discount) / 100)
            return String(format: "$%.2f (was $%.2f)", price, originalPrice)
        }
        return String(format: "$%.2f", price)
    }
}

struct Dispensary: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let logo: String?
    let rating: Double
    let deliveryTime: String // e.g., "30-45 min"
    let minimumOrder: Double?
    let deliveryFee: Double
    let address: Address

    var logoURL: URL? {
        guard let logo = logo else { return nil }
        return URL(string: logo)
    }
}

// MARK: - Sample Data (for previews)

extension Product {
    static let sample = Product(
        id: "1",
        name: "Blue Dream",
        description: "A popular sativa-dominant hybrid originating in California, Blue Dream delivers swift symptom relief without heavy sedative effects.",
        brand: "Premium Cannabis Co.",
        category: .flower,
        strainType: .hybrid,
        thcContent: 23.5,
        cbdContent: 0.5,
        basePrice: 45.00,
        images: [
            "https://images.unsplash.com/photo-1536939459926-301728717817?w=800"
        ],
        rating: 4.8,
        reviewCount: 256,
        effects: [.happy, .relaxed, .euphoric, .uplifted],
        dominantTerpenes: ["Myrcene", "Pinene", "Caryophyllene"],
        variants: [
            ProductVariant(id: "1", size: "1g", price: 15.00, discountPercent: nil, stock: 10, isAvailable: true),
            ProductVariant(id: "2", size: "3.5g", price: 45.00, discountPercent: 10, stock: 5, isAvailable: true),
            ProductVariant(id: "3", size: "7g", price: 80.00, discountPercent: 15, stock: 3, isAvailable: true)
        ],
        dispensary: .sample,
        isAvailable: true,
        createdAt: Date(),
        updatedAt: Date()
    )
}

extension Dispensary {
    static let sample = Dispensary(
        id: "1",
        name: "Green Leaf Dispensary",
        logo: nil,
        rating: 4.7,
        deliveryTime: "30-45 min",
        minimumOrder: 20.00,
        deliveryFee: 5.99,
        address: Address(
            id: "1",
            street: "123 Main St",
            city: "Minneapolis",
            state: "MN",
            zipCode: "55401",
            apartmentNumber: nil,
            deliveryInstructions: nil,
            isDefault: true,
            latitude: 44.9778,
            longitude: -93.2650
        )
    )
}
