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

struct CreateOrderParams: Codable {
    let userIdInput: UUID
    let dispensaryIdInput: UUID
    let deliveryAddressIdInput: String
    let paymentMethodIdInput: String
    let orderItemsInput: [[String: AnyEncodable]]
    let deliveryFeeInput: Double
    let taxInput: Double

    enum CodingKeys: String, CodingKey {
        case userIdInput = "user_id_input"
        case dispensaryIdInput = "dispensary_id_input"
        case deliveryAddressIdInput = "delivery_address_id_input"
        case paymentMethodIdInput = "payment_method_id_input"
        case orderItemsInput = "order_items_input"
        case deliveryFeeInput = "delivery_fee_input"
        case taxInput = "tax_input"
    }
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
        guard let userId = try? await supabase.client.auth.session.user.id,
              let dispensaryId = items.first?.product.dispensaryId else {
            throw AuthError.noAuthToken
        }

        // Prepare parameters for the RPC
        let subtotal = items.reduce(0) { $0 + $1.totalPrice }
        let deliveryFee = 5.99
        let tax = subtotal * 0.15 // 15% tax

        // Convert cart items to JSONB for the RPC
        let orderItemsPayload = items.map { item in
            [
                "product_id": item.productId,
                "variant_id": item.variant.id,
                "product_name": item.product.name,
                "product_image": item.product.images.first ?? "",
                "variant_size": item.variant.size,
                "quantity": item.quantity,
                "price": item.variant.price
            ]
        }

        let params = CreateOrderParams(
            userIdInput: userId,
            dispensaryIdInput: dispensaryId,
            deliveryAddressIdInput: deliveryAddress.id,
            paymentMethodIdInput: paymentMethod.id,
            orderItemsInput: orderItemsPayload,
            deliveryFeeInput: deliveryFee,
            taxInput: tax
        )

        // Call the RPC
        let createdOrder: Order = try await supabase.client
            .rpc("handle_new_order", params: params)
            .select()
            .single()
            .execute()
            .value

        // Cache the newly created order as the active order
        activeOrderCache = createdOrder
        activeOrderCacheTime = Date()

        return createdOrder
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
