//
//  CheckoutViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import Foundation
import ActivityKit

@MainActor
class CheckoutViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentStep: CheckoutStep = .address
    @Published var deliveryAddress: Address?
    @Published var deliveryTime: DeliveryTimeSlot?
    @Published var deliveryType: DeliveryType = .asap
    @Published var paymentMethod: PaymentMethod?
    @Published var orderPlaced = false
    @Published var placedOrder: Order?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false

    // MARK: - Properties
    let cartItems: [CartItem]
    private let orderRepository: OrderRepository
    private let cartRepository: CartRepository

    // MARK: - Initialization
    init(cartItems: [CartItem]) {
        self.cartItems = cartItems
        self.orderRepository = OrderRepository(supabaseManager: .shared)
        self.cartRepository = CartRepository(supabaseManager: .shared)
    }

    // MARK: - Computed Properties
    var subtotal: Double {
        cartItems.reduce(0) { $0 + $1.total }
    }

    var deliveryFee: Double {
        5.99
    }

    var tax: Double {
        subtotal * 0.15 // 15% tax
    }

    var total: Double {
        subtotal + deliveryFee + tax
    }

    var canProceedToNextStep: Bool {
        switch currentStep {
        case .address:
            return deliveryAddress != nil
        case .deliveryTime:
            return deliveryType == .asap || deliveryTime != nil
        case .payment:
            return paymentMethod != nil
        case .review:
            return true
        }
    }

    var progress: Double {
        Double(currentStep.rawValue + 1) / Double(CheckoutStep.allCases.count)
    }

    // MARK: - Navigation Methods
    func nextStep() {
        guard let nextStepRaw = CheckoutStep(rawValue: currentStep.rawValue + 1) else { return }
        currentStep = nextStepRaw
    }

    func previousStep() {
        guard currentStep.rawValue > 0,
              let previousStepRaw = CheckoutStep(rawValue: currentStep.rawValue - 1) else { return }
        currentStep = previousStepRaw
    }

    // MARK: - Order Placement
    func placeOrder() async {
        guard let address = deliveryAddress,
              let payment = paymentMethod else {
            errorMessage = "Please complete all required fields"
            showError = true
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            // Create order items from cart items
            let orderItems = cartItems.map { cartItem in
                OrderItem(
                    id: UUID().uuidString,
                    productId: cartItem.productId,
                    productName: cartItem.product.name,
                    productImage: cartItem.product.images.first,
                    variantId: cartItem.variant.id,
                    variantSize: cartItem.variant.size,
                    quantity: cartItem.quantity,
                    price: cartItem.variant.price,
                    total: cartItem.totalPrice
                )
            }

            // Create order object (in production, API would return this)
            let order = Order(
                id: UUID().uuidString,
                orderNumber: generateOrderNumber(),
                userId: "current_user_id",
                items: orderItems,
                status: .confirmed,
                statusHistory: [
                    OrderStatusUpdate(
                        id: UUID().uuidString,
                        status: .confirmed,
                        timestamp: Date(),
                        message: "Order confirmed"
                    )
                ],
                subtotal: subtotal,
                deliveryFee: deliveryFee,
                tax: tax,
                total: total,
                deliveryAddress: address,
                deliveryTime: deliveryType == .scheduled ? deliveryTime : nil,
                paymentMethod: payment,
                courier: nil,
                estimatedDelivery: calculateEstimatedDelivery(),
                actualDelivery: nil,
                createdAt: Date(),
                updatedAt: Date()
            )

            // Create order via repository
            let createdOrder = try await orderRepository.createOrder(
                items: orderItems,
                deliveryAddress: address,
                deliveryTime: deliveryType == .scheduled ? deliveryTime : nil,
                paymentMethod: payment
            )

            placedOrder = createdOrder

            // Clear cart
            try await cartRepository.clearCart()

            // Start live activity (iOS 16.1+)
            if #available(iOS 16.1, *) {
                await startLiveActivity(for: createdOrder)
            }

            orderPlaced = true

        } catch {
            errorMessage = "Failed to place order: \(error.localizedDescription)"
            showError = true
        }
    }

    // MARK: - Helper Methods
    private func generateOrderNumber() -> String {
        let letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        let randomString = String((0..<6).map { _ in letters.randomElement()! })
        return "DD\(randomString)"
    }

    private func calculateEstimatedDelivery() -> Date {
        switch deliveryType {
        case .asap:
            // 30-45 minutes
            return Date().addingTimeInterval(Double.random(in: 1800...2700))
        case .scheduled:
            return deliveryTime?.startTime ?? Date().addingTimeInterval(3600)
        }
    }

    @available(iOS 16.1, *)
    private func startLiveActivity(for order: Order) async {
        let attributes = OrderTrackingAttributes(
            orderId: order.id,
            orderNumber: order.orderNumber
        )

        let state = OrderTrackingAttributes.ContentState(
            status: order.status,
            estimatedDelivery: order.estimatedDelivery,
            courierName: order.courier?.name,
            courierLocation: order.courier?.currentLocation?.coordinate,
            progressPercentage: order.status.progressPercentage
        )

        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            print("✅ Live Activity started: \(activity.id)")
        } catch {
            print("❌ Failed to start Live Activity: \(error.localizedDescription)")
        }
    }

    func reset() {
        currentStep = .address
        deliveryAddress = nil
        deliveryTime = nil
        deliveryType = .asap
        paymentMethod = nil
        orderPlaced = false
        placedOrder = nil
        isLoading = false
        errorMessage = nil
        showError = false
    }
}

// MARK: - Live Activities Support
@available(iOS 16.1, *)
struct OrderTrackingAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var status: OrderStatus
        var estimatedDelivery: Date
        var courierName: String?
        var courierLocation: CLLocationCoordinate2D?
        var progressPercentage: Double
    }

    var orderId: String
    var orderNumber: String
}

// MARK: - CLLocationCoordinate2D Codable Extension
import CoreLocation

extension CLLocationCoordinate2D: Codable {
    enum CodingKeys: String, CodingKey {
        case latitude
        case longitude
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let latitude = try container.decode(Double.self, forKey: .latitude)
        let longitude = try container.decode(Double.self, forKey: .longitude)
        self.init(latitude: latitude, longitude: longitude)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
    }
}

extension CLLocationCoordinate2D: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(latitude)
        hasher.combine(longitude)
    }

    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
}
