//
//  ProductDetailViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

@MainActor
class ProductDetailViewModel: ObservableObject {
    @Published var product: Product
    @Published var selectedVariant: ProductVariant
    @Published var quantity = 1
    @Published var selectedImageIndex = 0
    @Published var isAddingToCart = false
    @Published var showAddedToCartConfirmation = false

    private let cartRepository: CartRepository

    init(product: Product, cartRepository: CartRepository = CartRepository()) {
        self.product = product
        self.selectedVariant = product.variants.first ?? ProductVariant(
            id: "default",
            size: "1g",
            price: product.basePrice,
            discountPercent: nil,
            stock: 10,
            isAvailable: true
        )
        self.cartRepository = cartRepository
    }

    // MARK: - Variant Selection

    func selectVariant(_ variant: ProductVariant) {
        selectedVariant = variant
    }

    // MARK: - Quantity Management

    func incrementQuantity() {
        guard quantity < selectedVariant.stock else { return }
        quantity += 1
    }

    func decrementQuantity() {
        guard quantity > 1 else { return }
        quantity -= 1
    }

    // MARK: - Cart Actions

    func addToCart() async {
        isAddingToCart = true

        do {
            _ = try await cartRepository.addToCart(
                product: product,
                variant: selectedVariant,
                quantity: quantity
            )

            showAddedToCartConfirmation = true

            // Reset quantity after adding
            quantity = 1

        } catch {
            print("❌ Error adding to cart: \(error)")
        }

        isAddingToCart = false
    }

    // MARK: - Image Gallery

    func selectImage(at index: Int) {
        selectedImageIndex = index
    }

    func nextImage() {
        selectedImageIndex = (selectedImageIndex + 1) % product.images.count
    }

    func previousImage() {
        selectedImageIndex = (selectedImageIndex - 1 + product.images.count) % product.images.count
    }
}
