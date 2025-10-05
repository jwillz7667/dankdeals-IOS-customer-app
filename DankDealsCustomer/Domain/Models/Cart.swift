//
//  Cart.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

struct Cart: Identifiable, Codable {
    let id: String
    var items: [CartItem]
    var subtotal: Double
    var deliveryFee: Double
    var tax: Double
    var total: Double
    var updatedAt: Date

    var itemCount: Int {
        items.reduce(0) { $0 + $1.quantity }
    }

    var isEmpty: Bool {
        items.isEmpty
    }

    mutating func updateTotals(deliveryFee: Double = 5.99, taxRate: Double = 0.15) {
        subtotal = items.reduce(0) { $0 + $1.totalPrice }
        self.deliveryFee = deliveryFee
        tax = subtotal * taxRate
        total = subtotal + deliveryFee + tax
        updatedAt = Date()
    }
}

struct CartItem: Identifiable, Codable, Hashable {
    let id: String
    let productId: String
    let product: Product
    let variant: ProductVariant
    var quantity: Int

    var totalPrice: Double {
        variant.price * Double(quantity)
    }

    var displayTotal: String {
        String(format: "$%.2f", totalPrice)
    }
}

// MARK: - Sample Data

extension Cart {
    static let sample: Cart = {
        var cart = Cart(
            id: "1",
            items: [
                CartItem(
                    id: "1",
                    productId: "1",
                    product: .sample,
                    variant: Product.sample.variants[1],
                    quantity: 1
                )
            ],
            subtotal: 0,
            deliveryFee: 0,
            tax: 0,
            total: 0,
            updatedAt: Date()
        )
        cart.updateTotals()
        return cart
    }()

    static let empty = Cart(
        id: "empty",
        items: [],
        subtotal: 0,
        deliveryFee: 0,
        tax: 0,
        total: 0,
        updatedAt: Date()
    )
}
