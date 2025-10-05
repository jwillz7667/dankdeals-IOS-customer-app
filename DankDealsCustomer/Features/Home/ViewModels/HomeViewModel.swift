//
//  HomeViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import CoreLocation

@MainActor
class HomeViewModel: ObservableObject {
    @Published var featuredProducts: [Product] = []
    @Published var popularProducts: [Product] = []
    @Published var categoryProducts: [Product] = []
    @Published var searchQuery = ""
    @Published var selectedCategory: ProductCategory?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showSearch = false

    private let productRepository: ProductRepository
    private let locationManager: LocationManager

    init(
        productRepository: ProductRepository = ProductRepository()
    ) {
        self.productRepository = productRepository
        self.locationManager = LocationManager.shared
    }

    // MARK: - Data Loading

    func loadHomeData() async {
        isLoading = true
        errorMessage = nil

        do {
            // Load featured and popular products in parallel
            async let featured = productRepository.fetchFeaturedProducts()
            async let popular = productRepository.fetchPopularProducts(
                near: locationManager.currentLocation
            )

            (featuredProducts, popularProducts) = try await (featured, popular)

        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error loading home data: \(error)")
        }

        isLoading = false
    }

    func refreshData() async {
        await loadHomeData()
    }

    // MARK: - Category Selection

    func selectCategory(_ category: ProductCategory) async {
        guard selectedCategory != category else {
            // Deselect if tapping same category
            selectedCategory = nil
            categoryProducts = []
            return
        }

        selectedCategory = category
        isLoading = true

        do {
            categoryProducts = try await productRepository.fetchProductsByCategory(
                category,
                limit: 20
            )
        } catch {
            errorMessage = "Failed to load \(category.displayName)"
            print("❌ Error loading category: \(error)")
        }

        isLoading = false
    }

    // MARK: - Search

    func performSearch() {
        guard !searchQuery.isEmpty else { return }
        showSearch = true
    }

    func clearSearch() {
        searchQuery = ""
        showSearch = false
    }

    // MARK: - User Actions

    func addToCart(product: Product, variant: ProductVariant) async {
        // Will be implemented when CartViewModel is created
        print("📦 Adding to cart: \(product.name) - \(variant.size)")
    }
}
