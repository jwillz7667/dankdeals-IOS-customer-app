//
//  Config.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import Foundation

/// Configuration manager for loading environment variables
enum Config {
    // MARK: - Supabase Configuration

    static var supabaseURL: String {
        guard let url = ProcessInfo.processInfo.environment["SUPABASE_URL"], !url.isEmpty else {
            fatalError("❌ SUPABASE_URL not found in environment variables. Please configure .env file.")
        }
        return url
    }

    static var supabaseAnonKey: String {
        guard let key = ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"], !key.isEmpty else {
            fatalError("❌ SUPABASE_ANON_KEY not found in environment variables. Please configure .env file.")
        }
        return key
    }

    // MARK: - API Configuration

    static var apiBaseURL: String {
        ProcessInfo.processInfo.environment["API_BASE_URL"] ?? "https://api.dankdealsmn.com"
    }

    static var wsBaseURL: String {
        ProcessInfo.processInfo.environment["WS_BASE_URL"] ?? "wss://api.dankdealsmn.com/ws"
    }

    // MARK: - Firebase Configuration (Optional)

    static var firebaseAPIKey: String? {
        ProcessInfo.processInfo.environment["FIREBASE_API_KEY"]
    }

    static var firebaseProjectID: String? {
        ProcessInfo.processInfo.environment["FIREBASE_PROJECT_ID"]
    }

    // MARK: - Feature Flags

    static var enableAnalytics: Bool {
        ProcessInfo.processInfo.environment["ENABLE_ANALYTICS"] == "true"
    }

    static var enableCrashlytics: Bool {
        ProcessInfo.processInfo.environment["ENABLE_CRASHLYTICS"] == "true"
    }

    static var enableRemoteConfig: Bool {
        ProcessInfo.processInfo.environment["ENABLE_REMOTE_CONFIG"] == "true"
    }

    // MARK: - Environment

    static var environment: Environment {
        let envString = ProcessInfo.processInfo.environment["ENVIRONMENT"] ?? "development"
        return Environment(rawValue: envString) ?? .development
    }

    enum Environment: String {
        case development
        case staging
        case production

        var isProduction: Bool {
            self == .production
        }

        var isDebug: Bool {
            self == .development
        }
    }

    // MARK: - Validation

    /// Validates that all required configuration is present
    static func validate() {
        print("🔧 Validating configuration...")

        do {
            _ = supabaseURL
            _ = supabaseAnonKey
            print("✅ Supabase configuration valid")
            print("   URL: \(supabaseURL)")
            print("   Environment: \(environment.rawValue)")
        } catch {
            print("❌ Configuration validation failed: \(error)")
        }
    }
}
