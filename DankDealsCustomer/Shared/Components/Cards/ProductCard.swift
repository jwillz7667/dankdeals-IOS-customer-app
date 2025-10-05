//
//  ProductCard.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct ProductCard: View {
    let product: Product
    var onTap: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // Product Image
            AsyncImage(url: product.primaryImageURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle()
                    .fill(Color.secondaryBackground)
                    .overlay {
                        ProgressView()
                    }
            }
            .frame(height: 140)
            .clipped()
            .cornerRadius(CornerRadius.md)

            // Product Info
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(product.name)
                    .font(.bodyMedium.weight(.semibold))
                    .foregroundColor(.primaryText)
                    .lineLimit(2)

                HStack(spacing: Spacing.xxs) {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundColor(.dankAccent)

                    Text(String(format: "%.1f", product.rating))
                        .font(.labelSmall)
                        .foregroundColor(.secondaryText)

                    Text("•")
                        .font(.labelSmall)
                        .foregroundColor(.tertiaryText)

                    Text(product.category.displayName)
                        .font(.labelSmall)
                        .foregroundColor(.secondaryText)
                }

                HStack {
                    Text(String(format: "$%.2f", product.basePrice))
                        .font(.bodyMedium.weight(.bold))
                        .foregroundColor(.dankPrimary)

                    Spacer()

                    if product.thcContent > 0 {
                        Text("\(Int(product.thcContent))% THC")
                            .font(.captionSmall)
                            .foregroundColor(.secondaryText)
                            .padding(.horizontal, Spacing.xs)
                            .padding(.vertical, Spacing.xxs)
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(CornerRadius.xs)
                    }
                }
            }
        }
        .padding(Spacing.xs)
        .background(Color.background)
        .cornerRadius(CornerRadius.md)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onTapGesture {
            onTap?()
        }
    }
}

#Preview {
    ScrollView {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: Spacing.md) {
            ForEach(0..<6, id: \.self) { _ in
                ProductCard(product: .sample)
            }
        }
        .padding()
    }
}
