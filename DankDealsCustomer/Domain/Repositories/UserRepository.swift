//
//  UserRepository.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

protocol UserRepositoryProtocol {
    func fetchUserProfile() async throws -> User
    func updateProfile(_ updates: [String: Any]) async throws -> User
    func fetchAddresses() async throws -> [Address]
    func addAddress(_ address: Address) async throws -> Address
    func updateAddress(id: String, updates: [String: Any]) async throws -> Address
    func deleteAddress(id: String) async throws
    func setDefaultAddress(id: String) async throws
    func fetchPaymentMethods() async throws -> [PaymentMethod]
    func addPaymentMethod(_ method: PaymentMethod) async throws -> PaymentMethod
    func deletePaymentMethod(id: String) async throws
    func setDefaultPaymentMethod(id: String) async throws
}

actor UserRepository: UserRepositoryProtocol {
    private let apiClient: APIClient
    private let supabase = SupabaseManager.shared

    // Cache
    private var cachedUser: User?
    private var cachedAddresses: [Address]?
    private var cachedPaymentMethods: [PaymentMethod]?
    private var cacheTimestamp: Date?
    private let cacheExpiration: TimeInterval = 300 // 5 minutes

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    // MARK: - User Profile

    func fetchUserProfile() async throws -> User {
        // Check cache
        if let cached = cachedUser,
           let timestamp = cacheTimestamp,
           Date().timeIntervalSince(timestamp) < cacheExpiration {
            return cached
        }

        // TODO: Fetch from Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        // Return sample user for now
        let user = User.sample

        // Update cache
        cachedUser = user
        cacheTimestamp = Date()

        return user
    }

    func updateProfile(_ updates: [String: Any]) async throws -> User {
        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        guard var user = cachedUser else {
            throw AuthError.noAuthToken
        }

        // Apply updates to cached user (simplified)
        cachedUser = user
        cacheTimestamp = Date()

        return user
    }

    // MARK: - Addresses

    func fetchAddresses() async throws -> [Address] {
        // Check cache
        if let cached = cachedAddresses,
           let timestamp = cacheTimestamp,
           Date().timeIntervalSince(timestamp) < cacheExpiration {
            return cached
        }

        // TODO: Fetch from Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        let addresses = [Address.sample, Address.sample2]

        // Update cache
        cachedAddresses = addresses

        return addresses
    }

    func addAddress(_ address: Address) async throws -> Address {
        // TODO: Insert via Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        cachedAddresses = nil
        return address
    }

    func updateAddress(id: String, updates: [String: Any]) async throws -> Address {
        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        cachedAddresses = nil
        return Address.sample
    }

    func deleteAddress(id: String) async throws {
        // TODO: Delete via Supabase
        try await Task.sleep(nanoseconds: 200_000_000)

        cachedAddresses = nil
    }

    func setDefaultAddress(id: String) async throws {
        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 200_000_000)

        cachedAddresses = nil
    }

    // MARK: - Payment Methods

    func fetchPaymentMethods() async throws -> [PaymentMethod] {
        // Check cache
        if let cached = cachedPaymentMethods,
           let timestamp = cacheTimestamp,
           Date().timeIntervalSince(timestamp) < cacheExpiration {
            return cached
        }

        // TODO: Fetch from Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        let methods = [PaymentMethod.sample, PaymentMethod.cash]

        // Update cache
        cachedPaymentMethods = methods

        return methods
    }

    func addPaymentMethod(_ method: PaymentMethod) async throws -> PaymentMethod {
        // TODO: Insert via Supabase
        try await Task.sleep(nanoseconds: 300_000_000)

        cachedPaymentMethods = nil
        return method
    }

    func deletePaymentMethod(id: String) async throws {
        // TODO: Delete via Supabase
        try await Task.sleep(nanoseconds: 200_000_000)

        cachedPaymentMethods = nil
    }

    func setDefaultPaymentMethod(id: String) async throws {
        // TODO: Update via Supabase
        try await Task.sleep(nanoseconds: 200_000_000)

        cachedPaymentMethods = nil
    }

    // MARK: - Cache Management

    func clearCache() {
        cachedUser = nil
        cachedAddresses = nil
        cachedPaymentMethods = nil
        cacheTimestamp = nil
    }
}
