//
//  Order.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import CoreLocation

struct Order: Identifiable, Codable {
    let id: String
    let orderNumber: String
    let userId: String
    let items: [OrderItem]
    let status: OrderStatus
    let statusHistory: [OrderStatusUpdate]
    let subtotal: Double
    let deliveryFee: Double
    let tax: Double
    let total: Double
    let deliveryAddress: Address
    let deliveryTime: DeliveryTimeSlot?
    let paymentMethod: PaymentMethod
    let courier: Courier?
    let estimatedDelivery: Date
    let actualDelivery: Date?
    let createdAt: Date
    let updatedAt: Date

    var formattedOrderNumber: String {
        "#\(orderNumber)"
    }

    var formattedTotal: String {
        String(format: "$%.2f", total)
    }
}

struct OrderItem: Identifiable, Codable {
    let id: String
    let productId: String
    let productName: String
    let productImage: String?
    let variantId: String?
    let variantSize: String?
    let quantity: Int
    let price: Double
    let total: Double

    var imageURL: URL? {
        guard let productImage = productImage else { return nil }
        return URL(string: productImage)
    }
}

enum OrderStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case confirmed = "confirmed"
    case preparing = "preparing"
    case readyForPickup = "ready_for_pickup"
    case pickedUp = "picked_up"
    case inTransit = "in_transit"
    case nearby = "nearby"
    case arrived = "arrived"
    case delivered = "delivered"
    case cancelled = "cancelled"

    var displayName: String {
        switch self {
        case .pending: return "Pending"
        case .confirmed: return "Confirmed"
        case .preparing: return "Preparing"
        case .readyForPickup: return "Ready for Pickup"
        case .pickedUp: return "Picked Up"
        case .inTransit: return "In Transit"
        case .nearby: return "Nearby"
        case .arrived: return "Driver Arrived"
        case .delivered: return "Delivered"
        case .cancelled: return "Cancelled"
        }
    }

    var icon: String {
        switch self {
        case .pending: return "clock.fill"
        case .confirmed: return "checkmark.circle.fill"
        case .preparing: return "bag.fill"
        case .readyForPickup: return "shippingbox.fill"
        case .pickedUp: return "figure.walk"
        case .inTransit: return "car.fill"
        case .nearby: return "mappin.circle.fill"
        case .arrived: return "location.fill"
        case .delivered: return "checkmark.seal.fill"
        case .cancelled: return "xmark.circle.fill"
        }
    }

    var progressPercentage: Double {
        switch self {
        case .pending: return 0.0
        case .confirmed: return 0.2
        case .preparing: return 0.3
        case .readyForPickup: return 0.4
        case .pickedUp: return 0.5
        case .inTransit: return 0.7
        case .nearby: return 0.85
        case .arrived: return 0.95
        case .delivered: return 1.0
        case .cancelled: return 0.0
        }
    }
}

struct OrderStatusUpdate: Identifiable, Codable {
    let id: String
    let status: OrderStatus
    let timestamp: Date
    let message: String?

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: timestamp)
    }
}

struct Courier: Identifiable, Codable {
    let id: String
    let name: String
    let phone: String
    let photo: String?
    let rating: Double
    let vehicleType: String
    let licensePlate: String
    let currentLocation: CourierLocation?

    var photoURL: URL? {
        guard let photo = photo else { return nil }
        return URL(string: photo)
    }
}

struct CourierLocation: Codable {
    let latitude: Double
    let longitude: Double
    let heading: Double?
    let timestamp: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct DeliveryTimeSlot: Identifiable, Codable {
    let id: String
    let date: Date
    let startTime: Date
    let endTime: Date
    let isAvailable: Bool

    var displayTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short

        let start = formatter.string(from: startTime)
        let end = formatter.string(from: endTime)

        return "\(start) - \(end)"
    }
}

// MARK: - Sample Data

extension Order {
    static let sample = Order(
        id: "1",
        orderNumber: "DD123456",
        userId: "user1",
        items: [
            OrderItem(
                id: "1",
                productId: "1",
                productName: "Blue Dream",
                productImage: "https://images.unsplash.com/photo-1536939459926-301728717817?w=800",
                variantId: "2",
                variantSize: "3.5g",
                quantity: 1,
                price: 45.00,
                total: 45.00
            )
        ],
        status: .inTransit,
        statusHistory: [
            OrderStatusUpdate(id: "1", status: .confirmed, timestamp: Date().addingTimeInterval(-3600), message: "Order confirmed"),
            OrderStatusUpdate(id: "2", status: .preparing, timestamp: Date().addingTimeInterval(-2400), message: "Preparing your order"),
            OrderStatusUpdate(id: "3", status: .pickedUp, timestamp: Date().addingTimeInterval(-1200), message: "Driver picked up your order"),
            OrderStatusUpdate(id: "4", status: .inTransit, timestamp: Date().addingTimeInterval(-600), message: "On the way")
        ],
        subtotal: 45.00,
        deliveryFee: 5.99,
        tax: 6.75,
        total: 57.74,
        deliveryAddress: Address.sample,
        deliveryTime: nil,
        paymentMethod: PaymentMethod.sample,
        courier: Courier(
            id: "1",
            name: "John Smith",
            phone: "+1 (555) 123-4567",
            photo: nil,
            rating: 4.9,
            vehicleType: "Toyota Prius",
            licensePlate: "ABC 123",
            currentLocation: CourierLocation(
                latitude: 44.9778,
                longitude: -93.2650,
                heading: 45.0,
                timestamp: Date()
            )
        ),
        estimatedDelivery: Date().addingTimeInterval(900), // 15 minutes
        actualDelivery: nil,
        createdAt: Date().addingTimeInterval(-3600),
        updatedAt: Date()
    )
}
