//
//  DeliveryTimeStep.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import SwiftUI

struct DeliveryTimeStep: View {
    @Binding var deliveryType: DeliveryType
    @Binding var selectedTime: DeliveryTimeSlot?
    let onContinue: () -> Void
    let onBack: () -> Void

    @StateObject private var viewModel = DeliveryTimeViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("When would you like delivery?")
                    .font(.title2.bold())

                Text("Choose your preferred delivery time")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()

            // Content
            ScrollView {
                VStack(spacing: 24) {
                    // Delivery Type Picker
                    Picker("Delivery Type", selection: $deliveryType) {
                        Text("ASAP").tag(DeliveryType.asap)
                        Text("Scheduled").tag(DeliveryType.scheduled)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if deliveryType == .asap {
                        // ASAP Delivery View
                        asapDeliveryView
                    } else {
                        // Scheduled Delivery View
                        scheduledDeliveryView
                    }
                }
                .padding(.bottom)
            }

            // Navigation Buttons
            VStack(spacing: 12) {
                if deliveryType == .scheduled, let slot = selectedTime {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)

                        Text("Scheduled for: \(slot.displayTime)")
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
                    .disabled(deliveryType == .scheduled && selectedTime == nil)
                }
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .task {
            await viewModel.loadTimeSlots()
        }
    }

    // MARK: - ASAP Delivery View
    private var asapDeliveryView: some View {
        VStack(spacing: 20) {
            // Icon
            Image(systemName: "clock.fill")
                .font(.system(size: 60))
                .foregroundColor(.brandPrimary)

            VStack(spacing: 8) {
                Text("Estimated Delivery")
                    .font(.headline)

                Text(viewModel.estimatedDeliveryTime)
                    .font(.title.bold())
                    .foregroundColor(.brandPrimary)
            }

            Text("Your order will be delivered as soon as possible")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            // Info Card
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Fast Delivery")
                        .font(.subheadline.weight(.medium))

                    Text("Orders typically arrive in 30-45 minutes")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(CornerRadius.medium)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(CornerRadius.large)
        .padding()
    }

    // MARK: - Scheduled Delivery View
    private var scheduledDeliveryView: some View {
        VStack(spacing: 20) {
            // Date Picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Select Date")
                    .font(.headline)

                DatePicker(
                    "Delivery Date",
                    selection: $viewModel.selectedDate,
                    in: Date()...,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .onChange(of: viewModel.selectedDate) { oldValue, newValue in
                    Task {
                        await viewModel.loadTimeSlots()
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(CornerRadius.medium)

            // Time Slots
            VStack(alignment: .leading, spacing: 12) {
                Text("Available Time Slots")
                    .font(.headline)

                if viewModel.isLoading {
                    ProgressView("Loading time slots...")
                        .frame(maxWidth: .infinity)
                        .padding()
                } else if viewModel.timeSlots.isEmpty {
                    Text("No time slots available for this date")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                } else {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        ForEach(viewModel.timeSlots) { slot in
                            TimeSlotButton(
                                slot: slot,
                                isSelected: selectedTime?.id == slot.id,
                                isAvailable: slot.isAvailable
                            ) {
                                selectedTime = slot
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .padding(.horizontal)
    }
}

// MARK: - Delivery Time ViewModel
@MainActor
class DeliveryTimeViewModel: ObservableObject {
    @Published var selectedDate = Date()
    @Published var timeSlots: [DeliveryTimeSlot] = []
    @Published var isLoading = false

    var estimatedDeliveryTime: String {
        let now = Date()
        let estimatedTime = now.addingTimeInterval(Double.random(in: 1800...2700)) // 30-45 min

        let formatter = DateFormatter()
        formatter.timeStyle = .short

        return formatter.string(from: estimatedTime)
    }

    func loadTimeSlots() async {
        isLoading = true
        defer { isLoading = false }

        // Simulate API call
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds

        // Generate time slots for selected date
        timeSlots = generateTimeSlots(for: selectedDate)
    }

    private func generateTimeSlots(for date: Date) -> [DeliveryTimeSlot] {
        let calendar = Calendar.current
        var slots: [DeliveryTimeSlot] = []

        // Create slots from 10 AM to 8 PM in 2-hour windows
        for hour in stride(from: 10, to: 20, by: 2) {
            guard let startTime = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date),
                  let endTime = calendar.date(bySettingHour: hour + 2, minute: 0, second: 0, of: date) else {
                continue
            }

            // Only show slots that are in the future
            let isAvailable = startTime > Date() && Bool.random() // Random availability for demo

            let slot = DeliveryTimeSlot(
                id: UUID().uuidString,
                date: date,
                startTime: startTime,
                endTime: endTime,
                isAvailable: isAvailable
            )

            slots.append(slot)
        }

        return slots
    }
}

// MARK: - Time Slot Button Component
struct TimeSlotButton: View {
    let slot: DeliveryTimeSlot
    let isSelected: Bool
    let isAvailable: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: {
            guard isAvailable else { return }
            onTap()
        }) {
            VStack(spacing: 8) {
                Text(slot.displayTime)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(textColor)

                if !isAvailable {
                    Text("Full")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(backgroundColor)
            .cornerRadius(CornerRadius.medium)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(borderColor, lineWidth: 2)
            )
            .opacity(isAvailable ? 1.0 : 0.5)
        }
        .disabled(!isAvailable)
        .buttonStyle(.plain)
    }

    private var backgroundColor: Color {
        if isSelected {
            return Color.brandPrimary.opacity(0.1)
        } else if isAvailable {
            return Color(.secondarySystemBackground)
        } else {
            return Color(.tertiarySystemBackground)
        }
    }

    private var borderColor: Color {
        isSelected ? Color.brandPrimary : Color.clear
    }

    private var textColor: Color {
        if isSelected {
            return .brandPrimary
        } else if isAvailable {
            return .primary
        } else {
            return .secondary
        }
    }
}

// MARK: - Preview
#Preview("Delivery Time Step - ASAP") {
    DeliveryTimeStep(
        deliveryType: .constant(.asap),
        selectedTime: .constant(nil),
        onContinue: {},
        onBack: {}
    )
}

#Preview("Delivery Time Step - Scheduled") {
    DeliveryTimeStep(
        deliveryType: .constant(.scheduled),
        selectedTime: .constant(nil),
        onContinue: {},
        onBack: {}
    )
}
