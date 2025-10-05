//
//  DeliveryAddressStep.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import SwiftUI

struct DeliveryAddressStep: View {
    @Binding var selectedAddress: Address?
    let onContinue: () -> Void

    @StateObject private var viewModel = AddressViewModel()
    @State private var showAddAddress = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Where should we deliver?")
                    .font(.title2.bold())

                Text("Select or add a delivery address")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()

            // Saved Addresses
            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isLoading {
                        ProgressView("Loading addresses...")
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else if viewModel.addresses.isEmpty {
                        // Empty State
                        VStack(spacing: 16) {
                            Image(systemName: "mappin.slash")
                                .font(.system(size: 60))
                                .foregroundColor(.secondary)

                            Text("No saved addresses")
                                .font(.headline)

                            Text("Add a delivery address to continue")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 40)
                    } else {
                        ForEach(viewModel.addresses) { address in
                            AddressCard(
                                address: address,
                                isSelected: selectedAddress?.id == address.id
                            ) {
                                selectedAddress = address
                            }
                        }
                    }

                    // Add New Address Button
                    Button {
                        showAddAddress = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)

                            Text("Add New Address")
                                .font(.body.weight(.medium))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.brandPrimary.opacity(0.1))
                        .foregroundColor(.brandPrimary)
                        .cornerRadius(CornerRadius.medium)
                    }
                }
                .padding()
            }
            .refreshable {
                await viewModel.loadAddresses()
            }

            // Continue Button
            VStack(spacing: 12) {
                if let address = selectedAddress {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)

                        Text("Delivering to: \(address.shortAddress)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Spacer()
                    }
                    .padding(.horizontal)
                }

                PrimaryButton("Continue") {
                    onContinue()
                }
                .disabled(selectedAddress == nil)
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .sheet(isPresented: $showAddAddress) {
            AddAddressSheet(onSave: { newAddress in
                Task {
                    await viewModel.saveAddress(newAddress)
                    selectedAddress = newAddress
                }
            })
        }
        .task {
            await viewModel.loadAddresses()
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

// MARK: - Address ViewModel
@MainActor
class AddressViewModel: ObservableObject {
    @Published var addresses: [Address] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false

    private let userRepository: UserRepository

    init() {
        self.userRepository = UserRepository(supabaseManager: .shared)
    }

    func loadAddresses() async {
        isLoading = true
        defer { isLoading = false }

        do {
            addresses = try await userRepository.fetchAddresses()
        } catch {
            errorMessage = "Failed to load addresses: \(error.localizedDescription)"
            showError = true
        }
    }

    func saveAddress(_ address: Address) async {
        do {
            let savedAddress = try await userRepository.addAddress(address)
            addresses.append(savedAddress)
        } catch {
            errorMessage = "Failed to save address: \(error.localizedDescription)"
            showError = true
        }
    }

    func deleteAddress(_ address: Address) async {
        do {
            try await userRepository.deleteAddress(id: address.id)
            addresses.removeAll { $0.id == address.id }
        } catch {
            errorMessage = "Failed to delete address: \(error.localizedDescription)"
            showError = true
        }
    }
}

// MARK: - Address Card Component
struct AddressCard: View {
    let address: Address
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Icon
                Image(systemName: address.isDefault ? "house.fill" : "mappin.circle.fill")
                    .font(.title2)
                    .foregroundColor(isSelected ? .brandPrimary : .secondary)
                    .frame(width: 40)

                // Address Details
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(address.street)
                            .font(.body.weight(.medium))
                            .foregroundColor(.primary)

                        if address.isDefault {
                            Text("DEFAULT")
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.brandPrimary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.brandPrimary.opacity(0.1))
                                .cornerRadius(4)
                        }
                    }

                    if let apartment = address.apartmentNumber, !apartment.isEmpty {
                        Text("Apt \(apartment)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Text("\(address.city), \(address.state) \(address.zipCode)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    if let instructions = address.deliveryInstructions, !instructions.isEmpty {
                        Text(instructions)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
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
    }
}

// MARK: - Add Address Sheet
struct AddAddressSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Address) -> Void

    @State private var street = ""
    @State private var apartmentNumber = ""
    @State private var city = "Minneapolis"
    @State private var state = "MN"
    @State private var zipCode = ""
    @State private var deliveryInstructions = ""
    @State private var isDefault = false
    @State private var isValidating = false

    var isFormValid: Bool {
        !street.isEmpty && !city.isEmpty && !state.isEmpty && !zipCode.isEmpty && zipCode.count == 5
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Address") {
                    TextField("Street Address", text: $street)
                        .textContentType(.streetAddressLine1)

                    TextField("Apt/Unit (Optional)", text: $apartmentNumber)
                        .textContentType(.streetAddressLine2)

                    TextField("City", text: $city)
                        .textContentType(.addressCity)

                    TextField("State", text: $state)
                        .textContentType(.addressState)

                    TextField("ZIP Code", text: $zipCode)
                        .textContentType(.postalCode)
                        .keyboardType(.numberPad)
                }

                Section("Delivery Instructions") {
                    TextField("e.g., Ring doorbell, leave at door", text: $deliveryInstructions, axis: .vertical)
                        .lineLimit(3...5)
                }

                Section {
                    Toggle("Set as default address", isOn: $isDefault)
                }
            }
            .navigationTitle("Add Address")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveAddress()
                    }
                    .disabled(!isFormValid)
                    .bold()
                }
            }
        }
    }

    private func saveAddress() {
        isValidating = true

        // In production, geocode the address to get coordinates
        // For now, using Minneapolis coordinates as default
        let address = Address(
            id: UUID().uuidString,
            street: street,
            city: city,
            state: state,
            zipCode: zipCode,
            apartmentNumber: apartmentNumber.isEmpty ? nil : apartmentNumber,
            deliveryInstructions: deliveryInstructions.isEmpty ? nil : deliveryInstructions,
            isDefault: isDefault,
            latitude: 44.9778, // Should be geocoded
            longitude: -93.2650
        )

        onSave(address)
        dismiss()
    }
}

// MARK: - Preview
#Preview("Delivery Address Step") {
    DeliveryAddressStep(
        selectedAddress: .constant(nil),
        onContinue: {}
    )
}

#Preview("Address Card") {
    VStack(spacing: 16) {
        AddressCard(
            address: .sample,
            isSelected: true,
            onTap: {}
        )

        AddressCard(
            address: .sample2,
            isSelected: false,
            onTap: {}
        )
    }
    .padding()
}

#Preview("Add Address Sheet") {
    AddAddressSheet(onSave: { _ in })
}
