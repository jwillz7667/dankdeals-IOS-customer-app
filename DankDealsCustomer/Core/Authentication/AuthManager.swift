//
//  AuthManager.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import AuthenticationServices

@MainActor
class AuthManager: ObservableObject {
    static let shared = AuthManager()

    @Published var currentUser: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false

    private init() {
        // Initialize without blocking - check auth status after app loads
    }

    // Call this after app launch
    func initialize() {
        Task {
            await checkAuthStatus()
        }
    }

    // MARK: - Authentication Status

    func checkAuthStatus() async {
        isLoading = true

        do {
            // Check if we have a valid token
            let tokenManager = TokenManager.shared
            if let token = try await tokenManager.getToken() {
                // Fetch user profile
                let userRepository = UserRepository()
                currentUser = try await userRepository.fetchUserProfile()
                isAuthenticated = true
            } else {
                isAuthenticated = false
            }
        } catch {
            print("❌ Auth check failed: \(error)")
            isAuthenticated = false
        }

        isLoading = false
    }

    // MARK: - Sign In

    func signIn(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }

        guard !email.isEmpty, !password.isEmpty else {
            throw AuthError.invalidCredentials
        }

        // Sign in with Supabase
        let supabase = SupabaseManager.shared
        let response = try await supabase.signIn(email: email, password: password)

        // Save access token
        let tokenManager = TokenManager.shared
        try await tokenManager.saveToken(response.session.accessToken, expiresIn: Double(response.session.expiresIn))

        // Save refresh token
        let keychain = KeychainManager.shared
        try await keychain.saveRefreshToken(response.session.refreshToken)

        // Fetch user profile
        let userRepository = UserRepository()
        currentUser = try await userRepository.fetchUserProfile()

        let userDefaults = UserDefaultsManager.shared
        isAuthenticated = true
        userDefaults.hasCompletedOnboarding = true
    }

    func signInWithApple(authorization: ASAuthorization) async throws {
        isLoading = true
        defer { isLoading = false }

        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            throw AuthError.invalidCredentials
        }

        // TODO: Send credential to backend for verification
        // For now, simulate successful authentication

        let token = "apple_token_\(UUID().uuidString)"
        let tokenManager = TokenManager.shared
        try await tokenManager.saveToken(token, expiresIn: 3600)

        // Extract user info
        let email = appleIDCredential.email ?? "user@icloud.com"
        let firstName = appleIDCredential.fullName?.givenName
        let lastName = appleIDCredential.fullName?.familyName

        currentUser = User(
            id: appleIDCredential.user,
            email: email,
            firstName: firstName,
            lastName: lastName,
            phone: nil,
            dateOfBirth: nil,
            profileImage: nil,
            isEmailVerified: true,
            isPhoneVerified: false,
            isAgeVerified: false, // Need to verify age separately
            preferences: .defaultPreferences,
            createdAt: Date(),
            updatedAt: Date()
        )

        isAuthenticated = true
    }

    // MARK: - Sign Up

    func signUp(email: String, password: String, firstName: String, lastName: String, dateOfBirth: Date) async throws {
        isLoading = true
        defer { isLoading = false }

        // Verify age (must be 21+)
        let age = Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
        guard age >= 21 else {
            throw AuthError.ageVerificationFailed
        }

        guard !email.isEmpty, !password.isEmpty else {
            throw AuthError.invalidCredentials
        }

        // Prepare user metadata
        let userData: [String: Any] = [
            "first_name": firstName,
            "last_name": lastName,
            "date_of_birth": ISO8601DateFormatter().string(from: dateOfBirth)
        ]

        // Sign up with Supabase (mocked)
        let supabase = SupabaseManager.shared
        let response = try await supabase.signUp(email: email, password: password, data: userData)

        // Save access token
        let tokenManager = TokenManager.shared
        try await tokenManager.saveToken(response.session.accessToken, expiresIn: Double(response.session.expiresIn))

        // Save refresh token
        let keychain = KeychainManager.shared
        try await keychain.saveRefreshToken(response.session.refreshToken)

        // Fetch user profile
        let userRepository = UserRepository()
        currentUser = try await userRepository.fetchUserProfile()

        let userDefaults = UserDefaultsManager.shared
        isAuthenticated = true
        userDefaults.hasVerifiedAge = true
        userDefaults.hasCompletedOnboarding = true
    }

    // MARK: - Sign Out

    func signOut() async throws {
        isLoading = true
        defer { isLoading = false }

        // Sign out from Supabase
        let supabase = SupabaseManager.shared
        try await supabase.signOut()

        // Clear tokens
        let tokenManager = TokenManager.shared
        try await tokenManager.clearToken()

        // Clear cached data
        currentUser = nil
        isAuthenticated = false

        // Clear user defaults (except onboarding status)
        let userDefaults = UserDefaultsManager.shared
        userDefaults.preferredPaymentMethod = nil
        userDefaults.lastSelectedAddress = nil
        userDefaults.clearSearchHistory()
    }

    // MARK: - Biometric Authentication

    func enableBiometricAuth() async throws -> Bool {
        let biometricAuth = BiometricAuth.shared
        guard await biometricAuth.isBiometricAvailable() else {
            throw BiometricError.notAvailable
        }

        let success = try await biometricAuth.authenticate(
            reason: "Enable biometric authentication for quick and secure access"
        )

        return success
    }

    func signInWithBiometrics() async throws {
        let biometricAuth = BiometricAuth.shared
        guard await biometricAuth.isBiometricAvailable() else {
            throw BiometricError.notAvailable
        }

        let success = try await biometricAuth.authenticateWithFallback(
            reason: "Sign in to DankDeals"
        )

        guard success else {
            throw AuthError.biometricAuthFailed
        }

        // Retrieve stored credentials or token
        let tokenManager = TokenManager.shared
        if let token = try await tokenManager.getToken() {
            isAuthenticated = true
            // TODO: Fetch user profile
        } else {
            throw AuthError.noAuthToken
        }
    }

    // MARK: - Password Reset

    func resetPassword(email: String) async throws {
        isLoading = true
        defer { isLoading = false }

        guard !email.isEmpty else {
            throw AuthError.invalidCredentials
        }

        // TODO: Implement API call to send password reset email
        try await Task.sleep(nanoseconds: 1_000_000_000)
    }

    // MARK: - Profile Update

    func updateProfile(_ updates: [String: Any]) async throws {
        isLoading = true
        defer { isLoading = false }

        // TODO: Implement API call to update profile
        try await Task.sleep(nanoseconds: 500_000_000)

        // Update local user object
        if let user = currentUser {
            // Apply updates to currentUser
            // This is simplified - in production, properly decode updates
            currentUser = user
        }
    }
}
