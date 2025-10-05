//
//  CartView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI
import Nuke
import NukeUI

struct CartView: View {
    @StateObject private var viewModel = CartViewModel()
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                if viewModel.isEmpty && !viewModel.isLoading {
                    emptyCartView
                } else {
                    cartContentView
                }
            }
            .navigationTitle("Cart")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }

                if !viewModel.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Clear") {
                            Task {
                                await viewModel.clearCart()
                            }
                        }
                        .foregroundColor(.red)
                    }
                }
            }
            .task {
                await viewModel.loadCart()
            }
            .sheet(isPresented: $viewModel.showCheckout) {
                if let cart = viewModel.cart, !cart.items.isEmpty {
                    CheckoutView(cartItems: cart.items)
                }
            }
        }
    }

    // MARK: - Cart Content

    private var cartContentView: some View {
        VStack(spacing: 0) {
            // Cart Items List
            ScrollView {
                LazyVStack(spacing: Spacing.md) {
                    ForEach(viewModel.cart?.items ?? []) { item in
                        CartItemRow(
                            item: item,
                            onQuantityChange: { newQuantity in
                                Task {
                                    await viewModel.updateQuantity(item: item, quantity: newQuantity)
                                }
                            },
                            onRemove: {
                                Task {
                                    await viewModel.removeItem(item)
                                }
                            }
                        )
                    }
                }
                .padding(Spacing.md)
            }
            .refreshable {
                await viewModel.refreshCart()
            }

            // Cart Summary
            cartSummary
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial)
            }
        }
    }

    // MARK: - Cart Summary

    private var cartSummary: some View {
        VStack(spacing: Spacing.md) {
            Divider()

            VStack(spacing: Spacing.sm) {
                SummaryRow(label: "Subtotal", value: viewModel.subtotal)
                SummaryRow(label: "Delivery Fee", value: viewModel.deliveryFee)
                SummaryRow(label: "Tax", value: viewModel.tax)

                Divider()

                HStack {
                    Text("Total")
                        .font(.headlineSmall)
                        .foregroundColor(.primaryText)

                    Spacer()

                    Text(String(format: "$%.2f", viewModel.total))
                        .font(.title3.bold())
                        .foregroundColor(.dankPrimary)
                }
            }

            Button {
                viewModel.proceedToCheckout()
            } label: {
                Text("Proceed to Checkout")
                    .font(.bodyLarge.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: ButtonHeight.lg)
                    .background(Color.dankPrimary)
                    .foregroundColor(.white)
                    .cornerRadius(CornerRadius.md)
            }
        }
        .padding(Spacing.md)
        .background(.ultraThinMaterial)
    }

    // MARK: - Empty Cart

    private var emptyCartView: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "cart")
                .font(.system(size: 80))
                .foregroundColor(.secondaryText)

            VStack(spacing: Spacing.sm) {
                Text("Your cart is empty")
                    .font(.headlineMedium)
                    .foregroundColor(.primaryText)

                Text("Add products to your cart to get started")
                    .font(.bodyMedium)
                    .foregroundColor(.secondaryText)
                    .multilineTextAlignment(.center)
            }

            Button {
                dismiss()
            } label: {
                Text("Start Shopping")
                    .font(.bodyLarge.weight(.semibold))
                    .padding(.horizontal, Spacing.xxl)
                    .padding(.vertical, Spacing.md)
                    .background(Color.dankPrimary)
                    .foregroundColor(.white)
                    .cornerRadius(CornerRadius.md)
            }
        }
        .padding(Spacing.xxl)
    }
}

// MARK: - Cart Item Row

struct CartItemRow: View {
    let item: CartItem
    let onQuantityChange: (Int) -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Product Image
            if let imageURL = item.product.primaryImageURL {
                LazyImage(url: imageURL) { state in
                    if let image = state.image {
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        Rectangle()
                            .fill(Color.secondaryBackground)
                    }
                }
                .frame(width: 80, height: 80)
                .cornerRadius(CornerRadius.md)
            }

            // Product Info
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(item.product.name)
                    .font(.bodyMedium.weight(.semibold))
                    .foregroundColor(.primaryText)
                    .lineLimit(2)

                Text(item.variant.size)
                    .font(.labelSmall)
                    .foregroundColor(.secondaryText)

                Text(String(format: "$%.2f", item.variant.price))
                    .font(.bodyMedium.weight(.bold))
                    .foregroundColor(.dankPrimary)
            }

            Spacer()

            // Quantity Controls
            VStack(spacing: Spacing.md) {
                HStack(spacing: Spacing.sm) {
                    Button {
                        if item.quantity > 1 {
                            onQuantityChange(item.quantity - 1)
                        }
                    } label: {
                        Image(systemName: "minus.circle")
                            .foregroundColor(item.quantity > 1 ? .dankPrimary : .gray)
                    }
                    .disabled(item.quantity <= 1)

                    Text("\(item.quantity)")
                        .font(.bodyMedium.weight(.semibold))
                        .frame(width: 30)

                    Button {
                        onQuantityChange(item.quantity + 1)
                    } label: {
                        Image(systemName: "plus.circle")
                            .foregroundColor(.dankPrimary)
                    }
                }

                Button(role: .destructive) {
                    onRemove()
                } label: {
                    Text("Remove")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding(Spacing.md)
        .background(Color.cardBackground)
        .cornerRadius(CornerRadius.md)
    }
}

// MARK: - Summary Row

struct SummaryRow: View {
    let label: String
    let value: Double

    var body: some View {
        HStack {
            Text(label)
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)

            Spacer()

            Text(String(format: "$%.2f", value))
                .font(.bodyMedium)
                .foregroundColor(.primaryText)
        }
    }
}

#Preview {
    CartView()
}
