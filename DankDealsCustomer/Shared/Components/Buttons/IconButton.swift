//
//  IconButton.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct IconButton: View {
    let icon: String
    let action: () -> Void
    var size: CGFloat = IconSize.md
    var backgroundColor: Color = .secondaryBackground
    var foregroundColor: Color = .primaryText

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.5, weight: .medium))
                .foregroundColor(foregroundColor)
                .frame(width: size, height: size)
                .background(backgroundColor)
                .clipShape(Circle())
        }
    }
}

#Preview {
    HStack(spacing: Spacing.md) {
        IconButton(icon: "heart.fill", action: {})

        IconButton(
            icon: "cart.fill",
            action: {},
            backgroundColor: .dankPrimary,
            foregroundColor: .white
        )

        IconButton(
            icon: "xmark",
            action: {},
            size: IconSize.sm
        )
    }
    .padding()
}
