//
//  CartRepository.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

protocol CartRepositoryProtocol {
    func fetchCart() async throws -> Cart
    func addToCart(product: Product, variant: ProductVariant, quantity: Int) async throws -> Cart
    func updateQuantity(itemId: String, quantity: Int) async throws -> Cart
    func removeItem(_ itemId: String) async throws -> Cart
    func clearCart() async throws
    func getItemCount() async -> Int
}

actor CartRepository: CartRepositoryProtocol {
    private let apiClient: APIClient
    private let supabase = SupabaseManager.shared

    // Local cache for cart
    private var cachedCart: Cart?
    private var cacheTimestamp: Date?
    private let cacheExpiration: TimeInterval = 60 // 1 minute

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Public Methods

    func fetchCart() async throws -> Cart {
        // Check cache first
        if let cached = cachedCart,
           let timestamp = cacheTimestamp,
           Date().timeIntervalSince(timestamp) < cacheExpiration {
            return cached
        }

        // TODO: Replace with real Supabase query
        try await Task.sleep(nanoseconds: 300_000_000)

        // Return cached cart or empty cart
        let cart = cachedCart ?? .empty

        // Update cache
        cacheTimestamp = Date()

        return cart
    }

    func addToCart(product: Product, variant: ProductVariant, quantity: Int) async throws -> Cart {
        // TODO: Implement real cart addition with Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        // Get or create cart
        var cart = cachedCart ?? .empty

        // Check if item exists
        if let index = cart.items.firstIndex(where: { $0.productId == product.id && $0.variant.id == variant.id }) {
            // Update quantity
            cart.items[index].quantity += quantity
        } else {
            // Add new item
            let newItem = CartItem(
                id: UUID().uuidString,
                productId: product.id,
                product: product,
                variant: variant,
                quantity: quantity
            )
            cart.items.append(newItem)
        }

        cart.updateTotals()

        // Update cache
        cachedCart = cart
        cacheTimestamp = Date()

        return cart
    }

    func updateQuantity(itemId: String, quantity: Int) async throws -> Cart {
        if quantity <= 0 {
            return try await removeItem(itemId)
        }

        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 200_000_000)

        guard var cart = cachedCart else {
            return try await fetchCart()
        }

        if let index = cart.items.firstIndex(where: { $0.id == itemId }) {
            cart.items[index].quantity = quantity
            cart.updateTotals()
        }

        cachedCart = cart
        return cart
    }

    func removeItem(_ itemId: String) async throws -> Cart {
        // TODO: Delete via Supabase
        try await Task.sleep(nanoseconds: 200_000_000)

        guard var cart = cachedCart else {
            return .empty
        }

        cart.items.removeAll { $0.id == itemId }
        cart.updateTotals()

        cachedCart = cart
        return cart
    }

    func clearCart() async throws {
        guard let userId = try? await supabase.client.auth.session.user.id else {
            // If no user is logged in, there's nothing to clear from the backend.
            // We can just clear the local cache and return.
            cachedCart = .empty
            cacheTimestamp = Date()
            return
        }

        // Delete all cart items for the current user from the database
        _ = try await supabase.client
            .from("cart_items")
            .delete()
            .eq("user_id", value: userId)
            .execute()

        // Clear local cache after successful deletion
        cachedCart = .empty
        cacheTimestamp = Date()
    }

    func getItemCount() async -> Int {
        if let cart = try? await fetchCart() {
            return cart.itemCount
        }
        return 0
    }

    // MARK: - Cache Management

    func invalidateCache() {
        cachedCart = nil
        cacheTimestamp = nil
    }
}
