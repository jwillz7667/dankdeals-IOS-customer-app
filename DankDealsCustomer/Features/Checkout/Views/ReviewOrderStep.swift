//
//  ReviewOrderStep.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import SwiftUI

struct ReviewOrderStep: View {
    let address: Address?
    let deliveryType: DeliveryType
    let deliveryTime: DeliveryTimeSlot?
    let payment: PaymentMethod?
    let items: [CartItem]
    let subtotal: Double
    let deliveryFee: Double
    let tax: Double
    let total: Double
    let isLoading: Bool
    let onPlaceOrder: () -> Void
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Review Your Order")
                    .font(.title2.bold())

                Text("Confirm details before placing order")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()

            // Content
            ScrollView {
                VStack(spacing: 20) {
                    // Delivery Address Section
                    if let address = address {
                        ReviewSection(
                            title: "Delivery Address",
                            icon: "location.fill",
                            iconColor: .blue
                        ) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(address.street)
                                    .font(.body.weight(.medium))

                                if let apartment = address.apartmentNumber, !apartment.isEmpty {
                                    Text("Apt \(apartment)")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }

                                Text("\(address.city), \(address.state) \(address.zipCode)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                if let instructions = address.deliveryInstructions, !instructions.isEmpty {
                                    HStack(spacing: 4) {
                                        Image(systemName: "note.text")
                                            .font(.caption)

                                        Text(instructions)
                                            .font(.caption)
                                    }
                                    .foregroundColor(.secondary)
                                    .padding(.top, 4)
                                }
                            }
                        }
                    }

                    // Delivery Time Section
                    ReviewSection(
                        title: "Delivery Time",
                        icon: "clock.fill",
                        iconColor: .orange
                    ) {
                        VStack(alignment: .leading, spacing: 4) {
                            if deliveryType == .asap {
                                Text("ASAP")
                                    .font(.body.weight(.medium))

                                Text("Estimated: 30-45 minutes")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            } else if let slot = deliveryTime {
                                Text("Scheduled")
                                    .font(.body.weight(.medium))

                                Text(slot.displayTime)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }

                    // Payment Method Section
                    if let payment = payment {
                        ReviewSection(
                            title: "Payment Method",
                            icon: "creditcard.fill",
                            iconColor: .green
                        ) {
                            HStack(spacing: 8) {
                                Image(systemName: payment.icon)
                                    .foregroundColor(.secondary)

                                Text(payment.displayName)
                                    .font(.body.weight(.medium))
                            }
                        }
                    }

                    // Order Items Section
                    ReviewSection(
                        title: "Order Items",
                        icon: "bag.fill",
                        iconColor: .purple
                    ) {
                        VStack(spacing: 12) {
                            ForEach(items) { item in
                                OrderItemReviewRow(item: item)
                            }
                        }
                    }

                    // Order Summary
                    VStack(spacing: 0) {
                        SummaryRow(label: "Subtotal", value: subtotal)
                        SummaryRow(label: "Delivery Fee", value: deliveryFee)
                        SummaryRow(label: "Tax (15%)", value: tax)

                        Divider()
                            .padding(.vertical, 12)

                        HStack {
                            Text("Total")
                                .font(.title3.bold())

                            Spacer()

                            Text(String(format: "$%.2f", total))
                                .font(.title3.bold())
                                .foregroundColor(.brandPrimary)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(CornerRadius.medium)
                }
                .padding()
            }

            // Action Buttons
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    SecondaryButton("Back") {
                        onBack()
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(isLoading)

                    PrimaryButton(isLoading ? "Placing Order..." : "Place Order") {
                        onPlaceOrder()
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(isLoading)
                }

                Text("By placing this order, you agree to our Terms of Service")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .overlay {
            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()

                ProgressView("Processing order...")
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(CornerRadius.medium)
            }
        }
    }
}

// MARK: - Review Section Component
struct ReviewSection<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(iconColor)

                Text(title)
                    .font(.headline)
            }

            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(CornerRadius.medium)
    }
}

// MARK: - Order Item Review Row
struct OrderItemReviewRow: View {
    let item: CartItem

    var body: some View {
        HStack(spacing: 12) {
            // Product Image
            AsyncImage(url: item.product.primaryImageURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.gray.opacity(0.2)
            }
            .frame(width: 50, height: 50)
            .cornerRadius(CornerRadius.small)

            // Product Details
            VStack(alignment: .leading, spacing: 4) {
                Text(item.product.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)

                Text(item.variant.size)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("Qty: \(item.quantity)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Price
            Text(String(format: "$%.2f", item.totalPrice))
                .font(.subheadline.weight(.medium))
        }
    }
}

// SummaryRow is defined in CartView.swift and reused here

// MARK: - Preview
#Preview {
    ReviewOrderStep(
        address: .sample,
        deliveryType: .asap,
        deliveryTime: nil,
        payment: .sample,
        items: Cart.sample.items,
        subtotal: 185.00,
        deliveryFee: 5.99,
        tax: 27.75,
        total: 218.74,
        isLoading: false,
        onPlaceOrder: {},
        onBack: {}
    )
}
