//
//  DankTextField.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct DankTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var keyboardType: UIKeyboardType = .default
    var isSecure: Bool = false

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: Spacing.sm) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.bodyMedium)
                    .foregroundColor(isFocused ? .dankPrimary : .secondaryText)
            }

            if isSecure {
                SecureField(placeholder, text: $text)
                    .font(.bodyMedium)
                    .keyboardType(keyboardType)
                    .focused($isFocused)
            } else {
                TextField(placeholder, text: $text)
                    .font(.bodyMedium)
                    .keyboardType(keyboardType)
                    .focused($isFocused)
            }
        }
        .padding(Spacing.md)
        .background(Color.secondaryBackground)
        .cornerRadius(CornerRadius.md)
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.md)
                .stroke(isFocused ? Color.dankPrimary : Color.clear, lineWidth: 2)
        )
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        DankTextField(
            placeholder: "Email",
            text: .constant(""),
            icon: "envelope.fill",
            keyboardType: .emailAddress
        )

        DankTextField(
            placeholder: "Password",
            text: .constant(""),
            icon: "lock.fill",
            isSecure: true
        )

        DankTextField(
            placeholder: "Search products...",
            text: .constant(""),
            icon: "magnifyingglass"
        )
    }
    .padding()
}
