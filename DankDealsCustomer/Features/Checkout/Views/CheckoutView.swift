//
//  CheckoutView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import SwiftUI

struct CheckoutView: View {
    let cartItems: [CartItem]
    @StateObject private var viewModel: CheckoutViewModel
    @Environment(\.dismiss) private var dismiss

    init(cartItems: [CartItem]) {
        self.cartItems = cartItems
        self._viewModel = StateObject(wrappedValue: CheckoutViewModel(cartItems: cartItems))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress Indicator
                CheckoutProgressBar(
                    currentStep: viewModel.currentStep,
                    progress: viewModel.progress
                )

                // Step Content
                TabView(selection: $viewModel.currentStep) {
                    // Step 1: Delivery Address
                    DeliveryAddressStep(
                        selectedAddress: $viewModel.deliveryAddress,
                        onContinue: { viewModel.nextStep() }
                    )
                    .tag(CheckoutStep.address)

                    // Step 2: Delivery Time
                    DeliveryTimeStep(
                        deliveryType: $viewModel.deliveryType,
                        selectedTime: $viewModel.deliveryTime,
                        onContinue: { viewModel.nextStep() },
                        onBack: { viewModel.previousStep() }
                    )
                    .tag(CheckoutStep.deliveryTime)

                    // Step 3: Payment
                    PaymentStep(
                        selectedPayment: $viewModel.paymentMethod,
                        onContinue: { viewModel.nextStep() },
                        onBack: { viewModel.previousStep() }
                    )
                    .tag(CheckoutStep.payment)

                    // Step 4: Review & Place Order
                    ReviewOrderStep(
                        address: viewModel.deliveryAddress,
                        deliveryType: viewModel.deliveryType,
                        deliveryTime: viewModel.deliveryTime,
                        payment: viewModel.paymentMethod,
                        items: cartItems,
                        subtotal: viewModel.subtotal,
                        deliveryFee: viewModel.deliveryFee,
                        tax: viewModel.tax,
                        total: viewModel.total,
                        isLoading: viewModel.isLoading,
                        onPlaceOrder: {
                            Task {
                                await viewModel.placeOrder()
                            }
                        },
                        onBack: { viewModel.previousStep() }
                    )
                    .tag(CheckoutStep.review)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: viewModel.currentStep)
            }
            .navigationTitle("Checkout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Order Placed!", isPresented: $viewModel.orderPlaced) {
                Button("Track Order") {
                    // Navigate to tracking
                    dismiss()
                }
                Button("Continue Shopping") {
                    viewModel.reset()
                    dismiss()
                }
            } message: {
                if let order = viewModel.placedOrder {
                    Text("Your order #\(order.orderNumber) is confirmed! Estimated delivery: \(order.estimatedDelivery.formatted(date: .omitted, time: .shortened))")
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                }
            }
        }
    }
}

// MARK: - Checkout Progress Bar
struct CheckoutProgressBar: View {
    let currentStep: CheckoutStep
    let progress: Double

    var body: some View {
        VStack(spacing: 16) {
            // Progress Bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))

                    // Progress
                    Rectangle()
                        .fill(Color.brandPrimary)
                        .frame(width: geometry.size.width * progress)
                }
            }
            .frame(height: 4)

            // Step Labels
            HStack(spacing: 0) {
                ForEach(CheckoutStep.allCases, id: \.self) { step in
                    VStack(spacing: 4) {
                        Image(systemName: step.icon)
                            .font(.caption)
                            .foregroundColor(step.rawValue <= currentStep.rawValue ? .brandPrimary : .gray)

                        Text(step.title)
                            .font(.caption2)
                            .foregroundColor(step.rawValue <= currentStep.rawValue ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
}

// MARK: - Preview
#Preview {
    CheckoutView(cartItems: Cart.sample.items)
}
