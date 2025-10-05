//
//  SecondaryButton.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct SecondaryButton: View {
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
                        .tint(.dankPrimary)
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
            .background(Color.clear)
            .foregroundColor(isDisabled ? .gray : .dankPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.md)
                    .stroke(isDisabled ? Color.gray : Color.dankPrimary, lineWidth: 2)
            )
        }
        .disabled(isDisabled || isLoading || isPerformingAction)
        .opacity(isDisabled ? 0.5 : 1.0)
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        SecondaryButton(title: "Cancel") {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }

        SecondaryButton(title: "View Details", action: {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }, icon: "eye.fill")

        SecondaryButton(title: "Disabled", action: {
            // No action
        }, isDisabled: true)
    }
    .padding()
}
