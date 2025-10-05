//
//  CartViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

@MainActor
class CartViewModel: ObservableObject {
    @Published var cart: Cart?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showCheckout = false

    private let cartRepository: CartRepository

    init(cartRepository: CartRepository = CartRepository()) {
        self.cartRepository = cartRepository
    }

    // MARK: - Data Loading

    func loadCart() async {
        isLoading = true
        errorMessage = nil

        do {
            cart = try await cartRepository.fetchCart()
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error loading cart: \(error)")
        }

        isLoading = false
    }

    func refreshCart() async {
        await loadCart()
    }

    // MARK: - Cart Management

    func updateQuantity(item: CartItem, quantity: Int) async {
        do {
            cart = try await cartRepository.updateQuantity(
                itemId: item.id,
                quantity: quantity
            )
        } catch {
            errorMessage = "Failed to update quantity"
            print("❌ Error updating quantity: \(error)")
        }
    }

    func removeItem(_ item: CartItem) async {
        do {
            cart = try await cartRepository.removeItem(item.id)
        } catch {
            errorMessage = "Failed to remove item"
            print("❌ Error removing item: \(error)")
        }
    }

    func clearCart() async {
        do {
            try await cartRepository.clearCart()
            cart = .empty
        } catch {
            errorMessage = "Failed to clear cart"
            print("❌ Error clearing cart: \(error)")
        }
    }

    // MARK: - Checkout

    func proceedToCheckout() {
        guard let cart = cart, !cart.isEmpty else { return }
        showCheckout = true
    }

    // MARK: - Computed Properties

    var itemCount: Int {
        cart?.itemCount ?? 0
    }

    var isEmpty: Bool {
        cart?.isEmpty ?? true
    }

    var subtotal: Double {
        cart?.subtotal ?? 0
    }

    var deliveryFee: Double {
        cart?.deliveryFee ?? 0
    }

    var tax: Double {
        cart?.tax ?? 0
    }

    var total: Double {
        cart?.total ?? 0
    }
}
