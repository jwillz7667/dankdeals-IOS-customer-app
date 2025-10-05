//
//  ContentView.swift
//  DankDealsCustomer
//
//  Created by Justin Williams on 10/4/25.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Logo/Icon
            Image(systemName: "leaf.fill")
                .font(.system(size: 80))
                .foregroundStyle(Color.dankPrimary)

            // Title
            VStack(spacing: 8) {
                Text("DANK DEALS")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.primaryText)

                Text("Premium Cannabis Delivery")
                    .font(.system(size: 16))
                    .foregroundColor(.secondaryText)
            }

            Spacer()

            // Temporary bypass button for development
            VStack(spacing: 16) {
                PrimaryButton(
                    title: "Continue as Guest",
                    action: {
                        // Temporarily bypass auth to see the app
                        Task {
                            authManager.isAuthenticated = true
                        }
                    }
                )
                .padding(.horizontal, 32)

                Text("Authentication coming soon")
                    .font(.caption)
                    .foregroundColor(.secondaryText)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.background)
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthManager.shared)
}
