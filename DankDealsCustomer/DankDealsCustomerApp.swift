//
//  DankDealsCustomerApp.swift
//  DankDealsCustomer
//
//  Created by Justin Williams on 10/4/25.
//

import SwiftUI
import SwiftData

@main
struct DankDealsCustomerApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    init() {
        // Initialize auth manager on app launch
        Task { @MainActor in
            AuthManager.shared.initialize()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(sharedModelContainer)
    }
}

@MainActor
struct RootView: View {
    @ObservedObject private var authManager = AuthManager.shared
    @ObservedObject private var userDefaults = UserDefaultsManager.shared

    var body: some View {
        if authManager.isAuthenticated {
            HomeView()
                .environmentObject(authManager)
        } else {
            ContentView()
                .environmentObject(authManager)
        }
    }
}
