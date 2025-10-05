//
//  SupabaseClient.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import Foundation
import Supabase

/// Production-ready Supabase client manager
/// Uses actor isolation for thread safety
actor SupabaseManager {
    // MARK: - Singleton
    static let shared = SupabaseManager()

    // MARK: - Properties
    private let client: SupabaseClient

    // MARK: - Initialization
    private init() {
        // Load configuration from environment
        let supabaseURL = Config.supabaseURL
        let supabaseKey = Config.supabaseAnonKey

        // Initialize Supabase client
        guard let url = URL(string: supabaseURL) else {
            fatalError("❌ Invalid Supabase URL: \(supabaseURL)")
        }

        self.client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: supabaseKey,
            options: SupabaseClientOptions(
                db: SupabaseClientOptions.DatabaseOptions(
                    schema: "public"
                ),
                auth: SupabaseClientOptions.AuthOptions(
                    autoRefreshToken: true,
                    persistSession: true,
                    detectSessionInURL: false
                ),
                global: SupabaseClientOptions.GlobalOptions(
                    headers: [
                        "X-Client-Info": "dankdeals-customer-ios/1.0.0"
                    ]
                )
            )
        )

        print("✅ Supabase client initialized")
        print("   URL: \(supabaseURL)")
        print("   Environment: \(Config.environment.rawValue)")
    }

    // MARK: - Public Access
    var database: SupabaseClient {
        client
    }

    // MARK: - Authentication Methods

    /// Sign in with email and password
    func signIn(email: String, password: String) async throws -> Session {
        let response = try await client.auth.signIn(
            email: email,
            password: password
        )
        return response.session
    }

    /// Sign up with email and password
    func signUp(email: String, password: String, data: [String: AnyJSON]? = nil) async throws -> Session {
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            data: data
        )

        guard let session = response.session else {
            throw SupabaseError.noSession
        }

        return session
    }

    /// Sign out current user
    func signOut() async throws {
        try await client.auth.signOut()
    }

    /// Get current session
    func session() async throws -> Session? {
        return try await client.auth.session
    }

    /// Get current user
    func currentUser() async throws -> User? {
        guard let session = try await session() else {
            return nil
        }
        return session.user
    }

    /// Refresh session
    func refreshSession() async throws -> Session {
        let response = try await client.auth.refreshSession()
        return response.session
    }

    // MARK: - Database Methods

    /// Access a table
    func from(_ table: String) -> PostgrestQueryBuilder {
        client.database.from(table)
    }

    /// Execute RPC function
    func rpc(_ function: String, params: [String: AnyJSON] = [:]) -> PostgrestFilterBuilder {
        client.database.rpc(function, params: params)
    }

    // MARK: - Realtime Methods

    /// Subscribe to table changes
    func subscribeToTable(
        _ table: String,
        event: String = "*",
        filter: String? = nil
    ) -> RealtimeChannelV2 {
        let channel = client.realtime.channel("public:\(table)")

        // Configure subscription
        var config = RealtimeChannelConfig(
            broadcast: BroadcastJoinConfig(
                acknowledgeBroadcasts: false,
                receiveOwnBroadcasts: false
            ),
            presence: PresenceJoinConfig(key: "")
        )

        if let filter = filter {
            // Add filter configuration
            // Note: Specific filter implementation depends on use case
        }

        return channel
    }

    /// Subscribe to order updates for real-time tracking
    func subscribeToOrderUpdates(orderId: String) -> RealtimeChannelV2 {
        let channel = client.realtime.channel("order:\(orderId)")

        // Listen for order status changes
        channel.onPostgresChange(
            AnyAction.self,
            schema: "public",
            table: "orders",
            filter: "id=eq.\(orderId)"
        ) { action in
            print("📦 Order update received: \(action)")
        }

        // Listen for courier location updates
        channel.onPostgresChange(
            AnyAction.self,
            schema: "public",
            table: "courier_locations",
            filter: "order_id=eq.\(orderId)"
        ) { action in
            print("📍 Courier location update received: \(action)")
        }

        return channel
    }

    // MARK: - Storage Methods

    /// Upload file to storage
    func uploadFile(bucket: String, path: String, data: Data, contentType: String = "image/jpeg") async throws -> String {
        let response = try await client.storage
            .from(bucket)
            .upload(
                path: path,
                file: data,
                options: FileOptions(
                    contentType: contentType,
                    upsert: false
                )
            )

        return response.path
    }

    /// Download file from storage
    func downloadFile(bucket: String, path: String) async throws -> Data {
        return try await client.storage
            .from(bucket)
            .download(path: path)
    }

    /// Get public URL for file
    func getPublicURL(bucket: String, path: String) throws -> URL {
        return try client.storage
            .from(bucket)
            .getPublicURL(path: path)
    }

    /// Create signed URL with expiration
    func createSignedURL(bucket: String, path: String, expiresIn: Int = 3600) async throws -> URL {
        return try await client.storage
            .from(bucket)
            .createSignedURL(path: path, expiresIn: expiresIn)
    }

    // MARK: - Helper Methods

    /// Check if user is authenticated
    func isAuthenticated() async -> Bool {
        do {
            let session = try await session()
            return session != nil
        } catch {
            return false
        }
    }

    /// Get user ID
    func getUserID() async throws -> UUID {
        guard let user = try await currentUser() else {
            throw SupabaseError.notAuthenticated
        }
        return user.id
    }
}

// MARK: - Supabase Errors

enum SupabaseError: LocalizedError {
    case notAuthenticated
    case noSession
    case invalidResponse
    case uploadFailed
    case downloadFailed

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "User is not authenticated"
        case .noSession:
            return "No active session found"
        case .invalidResponse:
            return "Invalid response from Supabase"
        case .uploadFailed:
            return "File upload failed"
        case .downloadFailed:
            return "File download failed"
        }
    }
}

// MARK: - Convenience Extensions

extension SupabaseManager {
    /// Fetch single record
    func fetchOne<T: Decodable>(_ table: String, id: String) async throws -> T {
        let response = try await from(table)
            .select()
            .eq("id", value: id)
            .single()
            .execute()

        return try response.value
    }

    /// Fetch all records with optional limit
    func fetchAll<T: Decodable>(_ table: String, limit: Int? = nil) async throws -> [T] {
        var query = from(table).select()

        if let limit = limit {
            query = query.limit(limit)
        }

        let response = try await query.execute()
        return try response.value
    }

    /// Insert record
    func insert<T: Encodable & Decodable>(_ table: String, value: T) async throws -> T {
        let response = try await from(table)
            .insert(value)
            .select()
            .single()
            .execute()

        return try response.value
    }

    /// Update record
    func update<T: Encodable & Decodable>(_ table: String, id: String, value: T) async throws -> T {
        let response = try await from(table)
            .update(value)
            .eq("id", value: id)
            .select()
            .single()
            .execute()

        return try response.value
    }

    /// Delete record
    func delete(_ table: String, id: String) async throws {
        _ = try await from(table)
            .delete()
            .eq("id", value: id)
            .execute()
    }
}
