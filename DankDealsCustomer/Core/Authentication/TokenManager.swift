//
//  TokenManager.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

actor TokenManager {
    static let shared = TokenManager()

    private let keychain = KeychainManager.shared
    private var currentToken: String?
    private var tokenExpiryDate: Date?

    private init() {}

    // MARK: - Token Management

    func saveToken(_ token: String, expiresIn: TimeInterval = 3600) async throws {
        currentToken = token
        tokenExpiryDate = Date().addingTimeInterval(expiresIn)

        try await keychain.saveAuthToken(token)
    }

    func getToken() async throws -> String? {
        // Return cached token if valid
        if let token = currentToken, !isTokenExpired() {
            return token
        }

        // Try to retrieve from keychain
        do {
            let token = try await keychain.retrieveAuthToken()
            currentToken = token
            return token
        } catch KeychainError.itemNotFound {
            return nil
        }
    }

    func refreshTokenIfNeeded() async throws -> String? {
        guard let token = try await getToken() else {
            return nil
        }

        // If token is about to expire (within 5 minutes), refresh it
        if isTokenExpiringSoon() {
            return try await refreshToken()
        }

        return token
    }

    func refreshToken() async throws -> String {
        // Get refresh token
        do {
            let refreshToken = try await keychain.retrieveRefreshToken()

            // TODO: Call API to refresh token
            // For now, just return the current token
            // In production, this would make an API call:
            // let newToken = try await apiClient.refreshToken(refreshToken)
            // try await saveToken(newToken)

            guard let token = currentToken else {
                throw AuthError.noAuthToken
            }

            return token
        } catch {
            throw AuthError.noRefreshToken
        }
    }

    func clearToken() async throws {
        currentToken = nil
        tokenExpiryDate = nil
        try await keychain.clearAuthTokens()
    }

    // MARK: - Token Validation

    func isTokenExpired() -> Bool {
        guard let expiryDate = tokenExpiryDate else {
            return true
        }
        return Date() >= expiryDate
    }

    func isTokenExpiringSoon(threshold: TimeInterval = 300) -> Bool {
        guard let expiryDate = tokenExpiryDate else {
            return true
        }
        return Date().addingTimeInterval(threshold) >= expiryDate
    }
}

enum AuthError: Error, LocalizedError {
    case noAuthToken
    case noRefreshToken
    case tokenExpired
    case invalidCredentials
    case userNotFound
    case emailAlreadyExists
    case ageVerificationFailed
    case biometricAuthFailed

    var errorDescription: String? {
        switch self {
        case .noAuthToken:
            return "No authentication token found"
        case .noRefreshToken:
            return "No refresh token found"
        case .tokenExpired:
            return "Your session has expired. Please log in again."
        case .invalidCredentials:
            return "Invalid email or password"
        case .userNotFound:
            return "User not found"
        case .emailAlreadyExists:
            return "An account with this email already exists"
        case .ageVerificationFailed:
            return "You must be 21 or older to use this app"
        case .biometricAuthFailed:
            return "Biometric authentication failed"
        }
    }
}
