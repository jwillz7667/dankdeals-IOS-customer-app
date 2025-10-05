//
//  PrimaryButton.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct PrimaryButton: View {
    let title: String
    let action: () async -> Void
    var isLoading: Bool = false
    var isDisabled: Bool = false
    var icon: String? = nil
    var height: CGFloat = ButtonHeight.lg

    @State private var isPerformingAction = false

    var body: some View {
        Button {
            Task {
                isPerformingAction = true
                await action()
                isPerformingAction = false
            }
        } label: {
            HStack(spacing: Spacing.sm) {
                if isLoading || isPerformingAction {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                }

                if let icon = icon {
                    Image(systemName: icon)
                        .font(.bodyLarge.weight(.semibold))
                }

                Text(title)
                    .font(.bodyLarge.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(isDisabled ? Color.gray : Color.dankPrimary)
            .foregroundColor(.white)
            .cornerRadius(CornerRadius.md)
        }
        .disabled(isDisabled || isLoading || isPerformingAction)
        .opacity(isDisabled ? 0.5 : 1.0)
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        PrimaryButton(title: "Continue") {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }

        PrimaryButton(title: "Add to Cart", action: {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }, icon: "cart.fill")

        PrimaryButton(title: "Disabled", action: {
            // No action
        }, isDisabled: true)

        PrimaryButton(title: "Loading", action: {
            // No action
        }, isLoading: true)
    }
    .padding()
}
