//
//  BiometricAuth.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import LocalAuthentication

actor BiometricAuth {
    static let shared = BiometricAuth()

    private let context = LAContext()

    private init() {}

    // MARK: - Biometric Availability

    func isBiometricAvailable() -> Bool {
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        return canEvaluate
    }

    func biometricType() -> BiometricType {
        guard isBiometricAvailable() else {
            return .none
        }

        switch context.biometryType {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .opticID:
            return .opticID
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }

    // MARK: - Authentication

    func authenticate(reason: String = "Authenticate to access DankDeals") async throws -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            if let error = error {
                throw BiometricError.from(error)
            }
            throw BiometricError.notAvailable
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            return success
        } catch let error as LAError {
            throw BiometricError.from(error)
        }
    }

    func authenticateWithFallback(reason: String = "Authenticate to access DankDeals") async throws -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        context.localizedFallbackTitle = "Use Passcode"

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication, // Falls back to passcode
                localizedReason: reason
            )
            return success
        } catch let error as LAError {
            throw BiometricError.from(error)
        }
    }
}

// MARK: - Biometric Types

enum BiometricType {
    case none
    case touchID
    case faceID
    case opticID

    var displayName: String {
        switch self {
        case .none: return "None"
        case .touchID: return "Touch ID"
        case .faceID: return "Face ID"
        case .opticID: return "Optic ID"
        }
    }

    var icon: String {
        switch self {
        case .none: return "lock.fill"
        case .touchID: return "touchid"
        case .faceID: return "faceid"
        case .opticID: return "opticid"
        }
    }
}

// MARK: - Biometric Errors

enum BiometricError: Error, LocalizedError {
    case notAvailable
    case notEnrolled
    case passcodeNotSet
    case authenticationFailed
    case userCancel
    case userFallback
    case systemCancel
    case appCancel
    case invalidContext
    case unknown

    static func from(_ error: Error) -> BiometricError {
        guard let laError = error as? LAError else {
            return .unknown
        }

        switch laError.code {
        case .biometryNotAvailable:
            return .notAvailable
        case .biometryNotEnrolled:
            return .notEnrolled
        case .passcodeNotSet:
            return .passcodeNotSet
        case .authenticationFailed:
            return .authenticationFailed
        case .userCancel:
            return .userCancel
        case .userFallback:
            return .userFallback
        case .systemCancel:
            return .systemCancel
        case .appCancel:
            return .appCancel
        case .invalidContext:
            return .invalidContext
        default:
            return .unknown
        }
    }

    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "Biometric authentication is not available on this device"
        case .notEnrolled:
            return "No biometrics enrolled. Please set up Face ID or Touch ID in Settings"
        case .passcodeNotSet:
            return "Passcode is not set. Please set a passcode in Settings"
        case .authenticationFailed:
            return "Authentication failed. Please try again"
        case .userCancel:
            return "Authentication cancelled"
        case .userFallback:
            return "User chose to use passcode"
        case .systemCancel:
            return "Authentication cancelled by system"
        case .appCancel:
            return "Authentication cancelled by app"
        case .invalidContext:
            return "Invalid authentication context"
        case .unknown:
            return "An unknown error occurred"
        }
    }
}
