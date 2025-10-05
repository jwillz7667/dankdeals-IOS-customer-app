//
//  OrderRepository.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

protocol OrderRepositoryProtocol {
    func createOrder(items: [CartItem], deliveryAddress: Address, deliveryTime: DeliveryTimeSlot?, paymentMethod: PaymentMethod) async throws -> Order
    func fetchOrders(status: OrderStatus?) async throws -> [Order]
    func fetchOrderDetail(id: String) async throws -> Order
    func fetchActiveOrder() async throws -> Order?
    func cancelOrder(id: String) async throws
    func rateOrder(id: String, rating: Int, review: String?) async throws
}

actor OrderRepository: OrderRepositoryProtocol {
    private let apiClient: APIClient
    private let supabase = SupabaseManager.shared

    // Cache for active order
    private var activeOrderCache: Order?
    private var activeOrderCacheTime: Date?
    private let cacheExpiration: TimeInterval = 30 // 30 seconds for active orders

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Public Methods

    func createOrder(
        items: [CartItem],
        deliveryAddress: Address,
        deliveryTime: DeliveryTimeSlot? = nil,
        paymentMethod: PaymentMethod
    ) async throws -> Order {
        // TODO: Create order via Supabase
        try await Task.sleep(nanoseconds: 500_000_000)

        // Calculate totals
        let subtotal = items.reduce(0) { $0 + $1.totalPrice }
        let deliveryFee = 5.99
        let tax = subtotal * 0.15 // 15% tax
        let total = subtotal + deliveryFee + tax

        // Create mock order
        let order = Order(
            id: UUID().uuidString,
            orderNumber: "DD\(Int.random(in: 100000...999999))",
            userId: "user_id",
            items: items.map { OrderItem(
                id: UUID().uuidString,
                productId: $0.productId,
                productName: $0.product.name,
                productImage: $0.product.images.first,
                variantId: $0.variant.id,
                variantSize: $0.variant.size,
                quantity: $0.quantity,
                price: $0.variant.price,
                total: $0.totalPrice
            )},
            status: .pending,
            statusHistory: [
                OrderStatusUpdate(
                    id: UUID().uuidString,
                    status: .pending,
                    timestamp: Date(),
                    message: "Order placed"
                )
            ],
            subtotal: subtotal,
            deliveryFee: deliveryFee,
            tax: tax,
            total: total,
            deliveryAddress: deliveryAddress,
            deliveryTime: deliveryTime,
            paymentMethod: paymentMethod,
            courier: nil,
            estimatedDelivery: Date().addingTimeInterval(2700), // 45 min
            actualDelivery: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        // Cache active order
        activeOrderCache = order
        activeOrderCacheTime = Date()

        return order
    }

    func fetchOrders(status: OrderStatus? = nil) async throws -> [Order] {
        // TODO: Fetch from Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        // Return sample orders
        return [Order.sample]
    }

    func fetchOrderDetail(id: String) async throws -> Order {
        // TODO: Fetch from Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        return Order.sample
    }

    func fetchActiveOrder() async throws -> Order? {
        // Check cache first
        if let cached = activeOrderCache,
           let timestamp = activeOrderCacheTime,
           Date().timeIntervalSince(timestamp) < cacheExpiration,
           !cached.status.isCompleted {
            return cached
        }

        // TODO: Fetch from Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        // Return nil for now (no active orders)
        return nil
    }

    func cancelOrder(id: String) async throws {
        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        if activeOrderCache?.id == id {
            activeOrderCache = nil
        }
    }

    func rateOrder(id: String, rating: Int, review: String? = nil) async throws {
        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 300_000_000)
    }

    // MARK: - Real-time Order Updates

    func subscribeToOrderUpdates(orderId: String) -> AsyncStream<Order> {
        // TODO: Implement real-time subscriptions with Supabase
        AsyncStream { continuation in
            // Placeholder - will be connected to Supabase Realtime
            continuation.finish()
        }
    }

    // MARK: - Cache Management

    func clearActiveOrderCache() {
        activeOrderCache = nil
        activeOrderCacheTime = nil
    }
}

// MARK: - Order Status Extension

extension OrderStatus {
    var isCompleted: Bool {
        self == .delivered || self == .cancelled
    }

    var isActive: Bool {
        !isCompleted
    }
}
