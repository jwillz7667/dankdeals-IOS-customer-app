//
//  ProductDetailView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI
import Nuke
import NukeUI

struct ProductDetailView: View {
    @StateObject private var viewModel: ProductDetailViewModel
    @Environment(\.dismiss) var dismiss

    init(product: Product) {
        _viewModel = StateObject(wrappedValue: ProductDetailViewModel(product: product))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    // Image Gallery
                    imageGallery

                    // Product Info
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        productHeader

                        Divider()

                        variantSelector

                        Divider()

                        cannabisInfo

                        if !viewModel.product.effects.isEmpty {
                            Divider()
                            effectsSection
                        }

                        Divider()

                        descriptionSection

                        Divider()

                        dispensaryInfo
                    }
                    .padding(.horizontal, Spacing.md)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondaryText)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                addToCartBar
            }
            .alert("Added to Cart", isPresented: $viewModel.showAddedToCartConfirmation) {
                Button("OK") {
                    viewModel.showAddedToCartConfirmation = false
                }
                Button("View Cart") {
                    // Navigate to cart
                    dismiss()
                }
            } message: {
                Text("\(viewModel.product.name) has been added to your cart")
            }
        }
    }

    // MARK: - Image Gallery

    private var imageGallery: some View {
        VStack(spacing: 0) {
            TabView(selection: $viewModel.selectedImageIndex) {
                ForEach(viewModel.product.imageURLs.indices, id: \.self) { index in
                    let url = viewModel.product.imageURLs[index]
                    LazyImage(url: url) { state in
                        if let image = state.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else if state.isLoading {
                            ProgressView()
                        } else {
                            Rectangle()
                                .fill(Color.secondaryBackground)
                                .overlay {
                                    Image(systemName: "photo")
                                        .foregroundColor(.secondaryText)
                                }
                        }
                    }
                    .tag(index)
                }
            }
            .frame(height: 400)
            .tabViewStyle(.page(indexDisplayMode: .never))

            // Image indicators
            if viewModel.product.images.count > 1 {
                HStack(spacing: Spacing.xs) {
                    ForEach(viewModel.product.images.indices, id: \.self) { index in
                        Circle()
                            .fill(viewModel.selectedImageIndex == index ? Color.dankPrimary : Color.secondaryText.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .onTapGesture {
                                viewModel.selectImage(at: index)
                            }
                    }
                }
                .padding(.vertical, Spacing.sm)
            }
        }
    }

    // MARK: - Product Header

    private var productHeader: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(viewModel.product.name)
                .font(.displaySmall)
                .foregroundColor(.primaryText)

            Text(viewModel.product.brand)
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)

            HStack(spacing: Spacing.md) {
                HStack(spacing: Spacing.xxs) {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundColor(.dankAccent)

                    Text(String(format: "%.1f", viewModel.product.rating))
                        .font(.labelMedium)
                        .foregroundColor(.primaryText)
                }

                Text("•")
                    .foregroundColor(.tertiaryText)

                Text("\(viewModel.product.reviewCount) reviews")
                    .font(.labelMedium)
                    .foregroundColor(.secondaryText)

                Spacer()

                Text(String(format: "$%.2f", viewModel.selectedVariant.price))
                    .font(.title3.bold())
                    .foregroundColor(.dankPrimary)
            }
        }
    }

    // MARK: - Variant Selector

    private var variantSelector: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Size")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(viewModel.product.variants) { variant in
                        VariantButton(
                            variant: variant,
                            isSelected: viewModel.selectedVariant.id == variant.id
                        ) {
                            viewModel.selectVariant(variant)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Cannabis Info

    private var cannabisInfo: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Cannabis Info")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            HStack(spacing: Spacing.lg) {
                InfoPill(
                    label: "THC",
                    value: String(format: "%.1f%%", viewModel.product.thcContent),
                    color: .green
                )

                InfoPill(
                    label: "CBD",
                    value: String(format: "%.1f%%", viewModel.product.cbdContent),
                    color: .blue
                )

                if let strainType = viewModel.product.strainType {
                    InfoPill(
                        label: "Type",
                        value: strainType.displayName,
                        color: .purple
                    )
                }
            }

            if let terpenes = viewModel.product.dominantTerpenes, !terpenes.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("Dominant Terpenes")
                        .font(.labelMedium)
                        .foregroundColor(.secondaryText)

                    HStack(spacing: Spacing.xs) {
                        ForEach(terpenes, id: \.self) { terpene in
                            Text(terpene)
                                .font(.caption)
                                .padding(.horizontal, Spacing.sm)
                                .padding(.vertical, Spacing.xxs)
                                .background(Color.secondaryBackground)
                                .cornerRadius(CornerRadius.sm)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Effects

    private var effectsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Effects")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            FlowLayout(spacing: Spacing.sm) {
                ForEach(viewModel.product.effects, id: \.self) { effect in
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: effect.icon)
                            .font(.caption)
                        Text(effect.displayName)
                            .font(.labelMedium)
                    }
                    .padding(.horizontal, Spacing.md)
                    .padding(.vertical, Spacing.sm)
                    .background(Color.dankPrimary.opacity(0.1))
                    .foregroundColor(.dankPrimary)
                    .cornerRadius(CornerRadius.md)
                }
            }
        }
    }

    // MARK: - Description

    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Description")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            Text(viewModel.product.description)
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)
        }
    }

    // MARK: - Dispensary Info

    private var dispensaryInfo: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Sold By")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            HStack(spacing: Spacing.md) {
                if let logoURL = viewModel.product.dispensary.logoURL {
                    LazyImage(url: logoURL) { state in
                        if let image = state.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            Rectangle()
                                .fill(Color.secondaryBackground)
                        }
                    }
                    .frame(width: 60, height: 60)
                    .cornerRadius(CornerRadius.md)
                }

                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(viewModel.product.dispensary.name)
                        .font(.bodyMedium.weight(.semibold))
                        .foregroundColor(.primaryText)

                    HStack(spacing: Spacing.xs) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(.dankAccent)

                        Text(String(format: "%.1f", viewModel.product.dispensary.rating))
                            .font(.labelSmall)
                            .foregroundColor(.secondaryText)

                        Text("•")
                            .foregroundColor(.tertiaryText)

                        Text(viewModel.product.dispensary.deliveryTime)
                            .font(.labelSmall)
                            .foregroundColor(.secondaryText)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondaryText)
            }
            .padding(Spacing.md)
            .background(Color.secondaryBackground)
            .cornerRadius(CornerRadius.md)
        }
    }

    // MARK: - Add to Cart Bar

    private var addToCartBar: some View {
        HStack(spacing: Spacing.md) {
            // Quantity Selector
            HStack(spacing: Spacing.md) {
                Button {
                    viewModel.decrementQuantity()
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .foregroundColor(viewModel.quantity > 1 ? .dankPrimary : .gray)
                }
                .disabled(viewModel.quantity <= 1)

                Text("\(viewModel.quantity)")
                    .font(.headline)
                    .frame(width: 30)

                Button {
                    viewModel.incrementQuantity()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.dankPrimary)
                }
            }

            // Add to Cart Button
            Button {
                Task {
                    await viewModel.addToCart()
                }
            } label: {
                HStack {
                    if viewModel.isAddingToCart {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "cart.fill")
                        Text("Add to Cart")
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: ButtonHeight.lg)
                .background(Color.dankPrimary)
                .foregroundColor(.white)
                .cornerRadius(CornerRadius.md)
            }
            .disabled(viewModel.isAddingToCart || !viewModel.selectedVariant.isAvailable)
        }
        .padding(Spacing.md)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Variant Button

struct VariantButton: View {
    let variant: ProductVariant
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.xs) {
                Text(variant.size)
                    .font(.labelLarge.weight(.semibold))

                Text(String(format: "$%.2f", variant.price))
                    .font(.labelSmall)

                if let discount = variant.discountPercent, discount > 0 {
                    Text("\(discount)% off")
                        .font(.captionSmall)
                        .foregroundColor(.green)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .frame(minWidth: 80)
            .background(isSelected ? Color.dankPrimary : Color.secondaryBackground)
            .foregroundColor(isSelected ? .white : .primaryText)
            .cornerRadius(CornerRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.md)
                    .stroke(isSelected ? Color.dankPrimary : Color.clear, lineWidth: 2)
            )
            .opacity(variant.isAvailable ? 1.0 : 0.5)
        }
        .disabled(!variant.isAvailable)
    }
}

// MARK: - Info Pill

struct InfoPill: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: Spacing.xxs) {
            Text(label)
                .font(.labelSmall)
                .foregroundColor(.secondaryText)

            Text(value)
                .font(.bodyMedium.weight(.bold))
                .foregroundColor(color)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(color.opacity(0.1))
        .cornerRadius(CornerRadius.md)
    }
}

#Preview {
    ProductDetailView(product: .sample)
}
