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

        guard let userId = try? await supabase.client.auth.session.user.id else {
            throw AuthError.noAuthToken
        }

        let response: [Address] = try await supabase.client
            .from("addresses")
            .select()
            .eq("user_id", value: userId)
            .order("is_default", ascending: false)
            .order("created_at", ascending: false)
            .execute()
            .value

        // Update cache
        cachedAddresses = response
        cacheTimestamp = Date()

        return response
    }

    func addAddress(_ address: Address) async throws -> Address {
        guard let userId = try? await supabase.client.auth.session.user.id else {
            throw AuthError.noAuthToken
        }

        var newAddress = address
        newAddress.userId = userId

        let response: Address = try await supabase.client
            .from("addresses")
            .insert(newAddress, returning: .representation)
            .select()
            .single()
            .execute()
            .value

        // Invalidate cache
        cachedAddresses = nil

        return response
    }

    func updateAddress(id: String, updates: [String: Any]) async throws -> Address {
        // Note: The `updates` dictionary must contain values compatible with JSON encoding.
        let response: Address = try await supabase.client
            .from("addresses")
            .update(updates, returning: .representation)
            .eq("id", value: id)
            .select()
            .single()
            .execute()
            .value

        // Invalidate cache
        cachedAddresses = nil

        return response
    }

    func deleteAddress(id: String) async throws {
        _ = try await supabase.client
            .from("addresses")
            .delete()
            .eq("id", value: id)
            .execute()

        // Invalidate cache
        cachedAddresses = nil
    }

    func setDefaultAddress(id: String) async throws {
        // The database trigger `ensure_single_default_address` handles unsetting the old default.
        _ = try await supabase.client
            .from("addresses")
            .update(["is_default": true])
            .eq("id", value: id)
            .execute()

        // Invalidate cache to reflect changes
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

        guard let userId = try? await supabase.client.auth.session.user.id else {
            throw AuthError.noAuthToken
        }

        let response: [PaymentMethod] = try await supabase.client
            .from("payment_methods")
            .select()
            .eq("user_id", value: userId)
            .order("is_default", ascending: false)
            .order("created_at", ascending: false)
            .execute()
            .value

        // Update cache
        cachedPaymentMethods = response
        cacheTimestamp = Date()

        return response
    }

    func addPaymentMethod(_ method: PaymentMethod) async throws -> PaymentMethod {
        guard let userId = try? await supabase.client.auth.session.user.id else {
            throw AuthError.noAuthToken
        }

        var newMethod = method
        newMethod.userId = userId

        let response: PaymentMethod = try await supabase.client
            .from("payment_methods")
            .insert(newMethod, returning: .representation)
            .select()
            .single()
            .execute()
            .value

        // Invalidate cache
        cachedPaymentMethods = nil

        return response
    }

    func deletePaymentMethod(id: String) async throws {
        _ = try await supabase.client
            .from("payment_methods")
            .delete()
            .eq("id", value: id)
            .execute()

        // Invalidate cache
        cachedPaymentMethods = nil
    }

    func setDefaultPaymentMethod(id: String) async throws {
        // The database trigger `ensure_single_default_payment` handles unsetting the old default.
        _ = try await supabase.client
            .from("payment_methods")
            .update(["is_default": true])
            .eq("id", value: id)
            .execute()

        // Invalidate cache to reflect changes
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
