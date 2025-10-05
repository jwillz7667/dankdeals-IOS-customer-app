//
//  UserDefaultsManager.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

@propertyWrapper
struct UserDefault<T> {
    let key: String
    let defaultValue: T
    let storage: UserDefaults

    init(key: String, defaultValue: T, storage: UserDefaults = .standard) {
        self.key = key
        self.defaultValue = defaultValue
        self.storage = storage
    }

    var wrappedValue: T {
        get {
            storage.object(forKey: key) as? T ?? defaultValue
        }
        set {
            storage.set(newValue, forKey: key)
        }
    }
}

@MainActor
final class UserDefaultsManager: ObservableObject {
    static let shared = UserDefaultsManager()

    private let storage = UserDefaults.standard

    // MARK: - Keys

    private enum Keys {
        static let hasCompletedOnboarding = "has_completed_onboarding"
        static let hasVerifiedAge = "has_verified_age"
        static let hasGrantedLocationPermission = "has_granted_location_permission"
        static let hasGrantedNotificationPermission = "has_granted_notification_permission"
        static let preferredPaymentMethod = "preferred_payment_method"
        static let lastSelectedAddress = "last_selected_address"
        static let isFirstLaunch = "is_first_launch"
        static let appLaunchCount = "app_launch_count"
        static let lastAppVersion = "last_app_version"
        static let preferredCategories = "preferred_categories"
        static let searchHistory = "search_history"
    }

    // MARK: - Onboarding & Permissions

    @UserDefault(key: Keys.hasCompletedOnboarding, defaultValue: false)
    var hasCompletedOnboarding: Bool

    @UserDefault(key: Keys.hasVerifiedAge, defaultValue: false)
    var hasVerifiedAge: Bool

    @UserDefault(key: Keys.hasGrantedLocationPermission, defaultValue: false)
    var hasGrantedLocationPermission: Bool

    @UserDefault(key: Keys.hasGrantedNotificationPermission, defaultValue: false)
    var hasGrantedNotificationPermission: Bool

    // MARK: - User Preferences

    @UserDefault(key: Keys.preferredPaymentMethod, defaultValue: nil)
    var preferredPaymentMethod: String?

    @UserDefault(key: Keys.lastSelectedAddress, defaultValue: nil)
    var lastSelectedAddress: String?

    @UserDefault(key: Keys.preferredCategories, defaultValue: [])
    var preferredCategories: [String]

    // MARK: - App State

    @UserDefault(key: Keys.isFirstLaunch, defaultValue: true)
    var isFirstLaunch: Bool

    @UserDefault(key: Keys.appLaunchCount, defaultValue: 0)
    var appLaunchCount: Int

    @UserDefault(key: Keys.lastAppVersion, defaultValue: nil)
    var lastAppVersion: String?

    // MARK: - Search History

    var searchHistory: [String] {
        get {
            storage.stringArray(forKey: Keys.searchHistory) ?? []
        }
        set {
            // Limit to last 20 searches
            let limited = Array(newValue.prefix(20))
            storage.set(limited, forKey: Keys.searchHistory)
        }
    }

    func addToSearchHistory(_ query: String) {
        var history = searchHistory
        // Remove duplicate if exists
        history.removeAll { $0 == query }
        // Add to beginning
        history.insert(query, at: 0)
        searchHistory = history
    }

    func clearSearchHistory() {
        searchHistory = []
    }

    // MARK: - Methods

    func incrementLaunchCount() {
        appLaunchCount += 1
    }

    func resetOnboarding() {
        hasCompletedOnboarding = false
        hasVerifiedAge = false
        hasGrantedLocationPermission = false
        hasGrantedNotificationPermission = false
    }

    func clearAll() {
        let dictionary = storage.dictionaryRepresentation()
        dictionary.keys.forEach { key in
            storage.removeObject(forKey: key)
        }
    }

    // MARK: - Codable Support

    func save<T: Encodable>(_ value: T, forKey key: String) throws {
        let encoder = JSONEncoder()
        let data = try encoder.encode(value)
        storage.set(data, forKey: key)
    }

    func retrieve<T: Decodable>(forKey key: String) throws -> T? {
        guard let data = storage.data(forKey: key) else {
            return nil
        }
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    }
}
