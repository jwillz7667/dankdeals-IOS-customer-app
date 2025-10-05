//
//  BrowseViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

@MainActor
class BrowseViewModel: ObservableObject {
    @Published var products: [Product] = []
    @Published var filteredProducts: [Product] = []
    @Published var filters = ProductFilters()
    @Published var sortOption: SortOption = .popular
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var hasMorePages = true
    @Published var currentPage = 0

    private let productRepository: ProductRepository
    private let pageSize = 20

    init(
        category: ProductCategory? = nil,
        productRepository: ProductRepository = ProductRepository()
    ) {
        self.productRepository = productRepository

        if let category = category {
            filters.categories = [category]
        }
    }

    // MARK: - Data Loading

    func loadProducts() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        do {
            let newProducts: [Product]

            if filters.categories.count == 1, let category = filters.categories.first {
                // Load by category
                newProducts = try await productRepository.fetchProductsByCategory(
                    category,
                    limit: pageSize
                )
            } else {
                // Load all products
                newProducts = try await productRepository.fetchProducts(
                    category: nil,
                    limit: pageSize,
                    offset: currentPage * pageSize
                )
            }

            if currentPage == 0 {
                products = newProducts
            } else {
                products.append(contentsOf: newProducts)
            }

            hasMorePages = newProducts.count >= pageSize
            applyFiltersAndSort()

        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error loading products: \(error)")
        }

        isLoading = false
    }

    func loadNextPage() async {
        guard hasMorePages, !isLoading else { return }
        currentPage += 1
        await loadProducts()
    }

    func refresh() async {
        currentPage = 0
        hasMorePages = true
        await loadProducts()
    }

    // MARK: - Filtering & Sorting

    func applyFiltersAndSort() {
        var result = products

        // Apply filters
        if !filters.categories.isEmpty {
            result = result.filter { filters.categories.contains($0.category) }
        }

        if let strainType = filters.strainType {
            result = result.filter { $0.strainType == strainType }
        }

        // THC filter
        result = result.filter {
            $0.thcContent >= filters.thcRange.lowerBound &&
            $0.thcContent <= filters.thcRange.upperBound
        }

        // CBD filter
        result = result.filter {
            $0.cbdContent >= filters.cbdRange.lowerBound &&
            $0.cbdContent <= filters.cbdRange.upperBound
        }

        // Price filter
        result = result.filter {
            $0.basePrice >= filters.priceRange.lowerBound &&
            $0.basePrice <= filters.priceRange.upperBound
        }

        // Effects filter
        if !filters.selectedEffects.isEmpty {
            result = result.filter { product in
                !Set(product.effects).isDisjoint(with: filters.selectedEffects)
            }
        }

        // Apply sorting
        result = sortProducts(result, by: sortOption)

        filteredProducts = result
    }

    private func sortProducts(_ products: [Product], by option: SortOption) -> [Product] {
        switch option {
        case .popular:
            return products.sorted { $0.reviewCount > $1.reviewCount }
        case .priceLow:
            return products.sorted { $0.basePrice < $1.basePrice }
        case .priceHigh:
            return products.sorted { $0.basePrice > $1.basePrice }
        case .rating:
            return products.sorted { $0.rating > $1.rating }
        case .newest:
            return products.sorted { $0.createdAt > $1.createdAt }
        }
    }

    func updateFilters(_ newFilters: ProductFilters) {
        filters = newFilters
        applyFiltersAndSort()
    }

    func updateSort(_ option: SortOption) {
        sortOption = option
        applyFiltersAndSort()
    }

    func clearFilters() {
        filters.reset()
        applyFiltersAndSort()
    }
}

// MARK: - Sort Options

enum SortOption: String, CaseIterable {
    case popular = "Most Popular"
    case priceLow = "Price: Low to High"
    case priceHigh = "Price: High to Low"
    case rating = "Highest Rated"
    case newest = "Newest"
}
