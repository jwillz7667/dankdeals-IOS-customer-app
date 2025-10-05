//
//  ProductRepository.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import CoreLocation

protocol ProductRepositoryProtocol {
    func fetchProducts(category: ProductCategory?, limit: Int?, offset: Int?) async throws -> [Product]
    func fetchProductDetail(id: String) async throws -> Product
    func searchProducts(query: String, filters: ProductFilters?) async throws -> [Product]
    func fetchFeaturedProducts() async throws -> [Product]
    func fetchPopularProducts(near location: CLLocation?) async throws -> [Product]
    func fetchProductsByCategory(_ category: ProductCategory, limit: Int?) async throws -> [Product]
}

actor ProductRepository: ProductRepositoryProtocol {
    private let apiClient: APIClient
    private let supabase = SupabaseManager.shared

    // Cache
    private var cachedProducts: [String: Product] = [:]
    private var cacheTimestamp: Date?
    private let cacheExpiration: TimeInterval = 300 // 5 minutes

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - Public Methods

    func fetchProducts(category: ProductCategory? = nil, limit: Int? = 20, offset: Int? = 0) async throws -> [Product] {
        // TODO: Replace with real Supabase query when configured
        // Temporary: Return sample data
        try await Task.sleep(nanoseconds: 500_000_000) // Simulate network delay

        var sampleProducts = generateSampleProducts()

        if let category = category {
            sampleProducts = sampleProducts.filter { $0.category == category }
        }

        let limitValue = limit ?? 20
        let offsetValue = offset ?? 0
        let endIndex = min(offsetValue + limitValue, sampleProducts.count)

        if offsetValue >= sampleProducts.count {
            return []
        }

        let result = Array(sampleProducts[offsetValue..<endIndex])

        // Update cache
        result.forEach { cachedProducts[$0.id] = $0 }
        cacheTimestamp = Date()

        return result
    }

    func fetchProductDetail(id: String) async throws -> Product {
        // Check cache first
        if let cached = cachedProducts[id],
           let timestamp = cacheTimestamp,
           Date().timeIntervalSince(timestamp) < cacheExpiration {
            return cached
        }

        // TODO: Fetch from API when configured
        try await Task.sleep(nanoseconds: 300_000_000)

        let allProducts = generateSampleProducts()
        guard let product = allProducts.first(where: { $0.id == id }) else {
            throw NetworkError.notFound
        }

        // Update cache
        cachedProducts[id] = product
        cacheTimestamp = Date()

        return product
    }

    func searchProducts(query: String, filters: ProductFilters? = nil) async throws -> [Product] {
        guard !query.isEmpty else {
            return []
        }

        // TODO: Replace with real Supabase full-text search
        try await Task.sleep(nanoseconds: 300_000_000)

        let allProducts = generateSampleProducts()
        let results = allProducts.filter {
            $0.name.lowercased().contains(query.lowercased()) ||
            $0.brand.lowercased().contains(query.lowercased()) ||
            $0.category.rawValue.lowercased().contains(query.lowercased())
        }

        return results
    }

    func fetchFeaturedProducts() async throws -> [Product] {
        // TODO: Replace with real Supabase query
        try await Task.sleep(nanoseconds: 400_000_000)

        let allProducts = generateSampleProducts()
        return Array(allProducts.prefix(6))
    }

    func fetchPopularProducts(near location: CLLocation? = nil) async throws -> [Product] {
        // TODO: Implement geospatial query for nearby products
        try await Task.sleep(nanoseconds: 400_000_000)

        let allProducts = generateSampleProducts()
        return Array(allProducts.sorted { $0.rating > $1.rating }.prefix(8))
    }

    func fetchProductsByCategory(_ category: ProductCategory, limit: Int? = 20) async throws -> [Product] {
        try await fetchProducts(category: category, limit: limit, offset: 0)
    }

    // MARK: - Cache Management

    func clearCache() {
        cachedProducts.removeAll()
        cacheTimestamp = nil
    }

    func preloadCache(products: [Product]) {
        products.forEach { cachedProducts[$0.id] = $0 }
        cacheTimestamp = Date()
    }
}

// MARK: - Product Filters

struct ProductFilters {
    var categories: Set<ProductCategory> = []
    var thcRange: ClosedRange<Double> = 0...100
    var cbdRange: ClosedRange<Double> = 0...50
    var priceRange: ClosedRange<Double> = 0...500
    var selectedEffects: Set<ProductEffect> = []
    var strainType: StrainType?

    mutating func reset() {
        self = ProductFilters()
    }
}
