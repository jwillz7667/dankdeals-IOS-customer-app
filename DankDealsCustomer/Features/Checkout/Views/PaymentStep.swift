//
//  PaymentStep.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import SwiftUI

struct PaymentStep: View {
    @Binding var selectedPayment: PaymentMethod?
    let onContinue: () -> Void
    let onBack: () -> Void

    @StateObject private var viewModel = PaymentViewModel()
    @State private var showAddCard = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("How would you like to pay?")
                    .font(.title2.bold())

                Text("Select or add a payment method")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()

            // Content
            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isLoading {
                        ProgressView("Loading payment methods...")
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else {
                        // Saved Payment Methods
                        ForEach(viewModel.paymentMethods) { method in
                            PaymentMethodCard(
                                method: method,
                                isSelected: selectedPayment?.id == method.id
                            ) {
                                selectedPayment = method
                            }
                        }

                        // Apple Pay
                        PaymentMethodCard(
                            method: .applePay,
                            isSelected: selectedPayment?.type == .applePay
                        ) {
                            selectedPayment = .applePay
                        }

                        // Cash on Delivery
                        PaymentMethodCard(
                            method: .cash,
                            isSelected: selectedPayment?.type == .cash
                        ) {
                            selectedPayment = .cash
                        }

                        // Add Card Button
                        Button {
                            showAddCard = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)

                                Text("Add Credit/Debit Card")
                                    .font(.body.weight(.medium))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.brandPrimary.opacity(0.1))
                            .foregroundColor(.brandPrimary)
                            .cornerRadius(CornerRadius.medium)
                        }
                    }
                }
                .padding()
            }
            .refreshable {
                await viewModel.loadPaymentMethods()
            }

            // Navigation Buttons
            VStack(spacing: 12) {
                if let payment = selectedPayment {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)

                        Text("Paying with: \(payment.displayName)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Spacer()
                    }
                    .padding(.horizontal)
                }

                HStack(spacing: 12) {
                    SecondaryButton("Back") {
                        onBack()
                    }
                    .frame(maxWidth: .infinity)

                    PrimaryButton("Continue") {
                        onContinue()
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(selectedPayment == nil)
                }
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .sheet(isPresented: $showAddCard) {
            AddPaymentMethodSheet(onSave: { newMethod in
                Task {
                    await viewModel.savePaymentMethod(newMethod)
                    selectedPayment = newMethod
                }
            })
        }
        .task {
            await viewModel.loadPaymentMethods()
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

// MARK: - Payment ViewModel
@MainActor
class PaymentViewModel: ObservableObject {
    @Published var paymentMethods: [PaymentMethod] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false

    private let userRepository: UserRepository

    init() {
        self.userRepository = UserRepository(supabaseManager: .shared)
    }

    func loadPaymentMethods() async {
        isLoading = true
        defer { isLoading = false }

        do {
            paymentMethods = try await userRepository.fetchPaymentMethods()
        } catch {
            errorMessage = "Failed to load payment methods: \(error.localizedDescription)"
            showError = true
        }
    }

    func savePaymentMethod(_ method: PaymentMethod) async {
        do {
            let savedMethod = try await userRepository.addPaymentMethod(method)
            paymentMethods.append(savedMethod)
        } catch {
            errorMessage = "Failed to save payment method: \(error.localizedDescription)"
            showError = true
        }
    }

    func deletePaymentMethod(_ method: PaymentMethod) async {
        do {
            try await userRepository.deletePaymentMethod(id: method.id)
            paymentMethods.removeAll { $0.id == method.id }
        } catch {
            errorMessage = "Failed to delete payment method: \(error.localizedDescription)"
            showError = true
        }
    }
}

// MARK: - Payment Method Card Component
struct PaymentMethodCard: View {
    let method: PaymentMethod
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Icon
                ZStack {
                    Circle()
                        .fill(iconBackgroundColor)
                        .frame(width: 50, height: 50)

                    Image(systemName: method.icon)
                        .font(.title3)
                        .foregroundColor(isSelected ? .brandPrimary : .secondary)
                }

                // Details
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(method.displayName)
                            .font(.body.weight(.medium))
                            .foregroundColor(.primary)

                        if method.isDefault {
                            Text("DEFAULT")
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.brandPrimary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.brandPrimary.opacity(0.1))
                                .cornerRadius(4)
                        }

                        if method.isExpired {
                            Text("EXPIRED")
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.red)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(4)
                        }
                    }

                    if method.type == .card, let expiry = method.expiryDisplay {
                        Text("Expires \(expiry)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else if method.type == .cash {
                        Text("Pay when the order arrives")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else if method.type == .applePay {
                        Text("Quick and secure payment")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Selection Indicator
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.brandPrimary)
                }
            }
            .padding()
            .background(isSelected ? Color.brandPrimary.opacity(0.05) : Color(.secondarySystemBackground))
            .cornerRadius(CornerRadius.medium)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(isSelected ? Color.brandPrimary : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .disabled(method.isExpired)
        .opacity(method.isExpired ? 0.5 : 1.0)
    }

    private var iconBackgroundColor: Color {
        isSelected ? Color.brandPrimary.opacity(0.1) : Color(.tertiarySystemBackground)
    }
}

// MARK: - Add Payment Method Sheet
struct AddPaymentMethodSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (PaymentMethod) -> Void

    @State private var cardNumber = ""
    @State private var cardholderName = ""
    @State private var expiryMonth = ""
    @State private var expiryYear = ""
    @State private var cvv = ""
    @State private var isDefault = false
    @State private var isProcessing = false

    var isFormValid: Bool {
        cardNumber.count == 19 && // formatted with spaces
        !cardholderName.isEmpty &&
        expiryMonth.count == 2 &&
        expiryYear.count == 2 &&
        cvv.count >= 3
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Card Information") {
                    TextField("Card Number", text: $cardNumber)
                        .textContentType(.creditCardNumber)
                        .keyboardType(.numberPad)
                        .onChange(of: cardNumber) { oldValue, newValue in
                            cardNumber = formatCardNumber(newValue)
                        }

                    TextField("Cardholder Name", text: $cardholderName)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)

                    HStack(spacing: 12) {
                        TextField("MM", text: $expiryMonth)
                            .keyboardType(.numberPad)
                            .frame(width: 60)
                            .onChange(of: expiryMonth) { oldValue, newValue in
                                expiryMonth = String(newValue.prefix(2))
                            }

                        Text("/")

                        TextField("YY", text: $expiryYear)
                            .keyboardType(.numberPad)
                            .frame(width: 60)
                            .onChange(of: expiryYear) { oldValue, newValue in
                                expiryYear = String(newValue.prefix(2))
                            }

                        Spacer()

                        TextField("CVV", text: $cvv)
                            .keyboardType(.numberPad)
                            .frame(width: 80)
                            .onChange(of: cvv) { oldValue, newValue in
                                cvv = String(newValue.prefix(4))
                            }
                    }
                }

                Section {
                    Toggle("Set as default payment method", isOn: $isDefault)
                }

                Section {
                    HStack {
                        Image(systemName: "lock.shield.fill")
                            .foregroundColor(.green)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Your card is secure")
                                .font(.subheadline.weight(.medium))

                            Text("All payment information is encrypted")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }
                }
            }
            .navigationTitle("Add Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveCard()
                    }
                    .disabled(!isFormValid || isProcessing)
                    .bold()
                }
            }
        }
    }

    private func formatCardNumber(_ input: String) -> String {
        let digitsOnly = input.filter { $0.isNumber }
        let limited = String(digitsOnly.prefix(16))

        var formatted = ""
        for (index, character) in limited.enumerated() {
            if index > 0 && index % 4 == 0 {
                formatted += " "
            }
            formatted.append(character)
        }

        return formatted
    }

    private func saveCard() {
        isProcessing = true

        // In production, tokenize card with payment processor
        let last4 = String(cardNumber.filter { $0.isNumber }.suffix(4))
        let brand = detectCardBrand(cardNumber)

        let paymentMethod = PaymentMethod(
            id: UUID().uuidString,
            type: .card,
            last4: last4,
            cardBrand: brand,
            expiryMonth: Int(expiryMonth),
            expiryYear: Int("20\(expiryYear)"),
            isDefault: isDefault
        )

        onSave(paymentMethod)
        dismiss()
    }

    private func detectCardBrand(_ number: String) -> CardBrand {
        let digits = number.filter { $0.isNumber }

        if digits.hasPrefix("4") {
            return .visa
        } else if digits.hasPrefix("5") {
            return .mastercard
        } else if digits.hasPrefix("3") {
            return .amex
        } else if digits.hasPrefix("6") {
            return .discover
        } else {
            return .unknown
        }
    }
}

// MARK: - Preview
#Preview("Payment Step") {
    PaymentStep(
        selectedPayment: .constant(nil),
        onContinue: {},
        onBack: {}
    )
}

#Preview("Payment Method Card") {
    VStack(spacing: 16) {
        PaymentMethodCard(
            method: .sample,
            isSelected: true,
            onTap: {}
        )

        PaymentMethodCard(
            method: .cash,
            isSelected: false,
            onTap: {}
        )

        PaymentMethodCard(
            method: .applePay,
            isSelected: false,
            onTap: {}
        )
    }
    .padding()
}

#Preview("Add Payment Method") {
    AddPaymentMethodSheet(onSave: { _ in })
}
