//
//  OrderTrackingView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import SwiftUI
import MapKit

struct OrderTrackingView: View {
    let orderId: String
    @StateObject private var viewModel: OrderTrackingViewModel
    @Environment(\.dismiss) private var dismiss

    init(orderId: String) {
        self.orderId = orderId
        self._viewModel = StateObject(wrappedValue: OrderTrackingViewModel(orderId: orderId))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Live Map
                mapView
                    .frame(height: 350)
                    .cornerRadius(CornerRadius.large)

                // Order Status Timeline
                if !viewModel.statusHistory.isEmpty {
                    OrderStatusTimeline(
                        statuses: viewModel.statusHistory,
                        currentStatus: viewModel.currentStatus
                    )
                    .padding(.horizontal)
                }

                // ETA Card
                if let estimatedDelivery = viewModel.estimatedDelivery {
                    ETACard(
                        estimatedTime: estimatedDelivery,
                        deliveryAddress: viewModel.deliveryAddress
                    )
                    .padding(.horizontal)
                }

                // Courier Info
                if let courier = viewModel.courier {
                    CourierInfoCard(
                        courier: courier,
                        onMessage: { viewModel.messageCourier() },
                        onCall: { viewModel.callCourier() }
                    )
                    .padding(.horizontal)
                }

                // Order Items
                if !viewModel.orderItems.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Order Items")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 8) {
                            ForEach(viewModel.orderItems) { item in
                                OrderItemTrackingRow(item: item)
                                    .padding(.horizontal)
                            }
                        }
                    }
                }

                // Support Button
                Button {
                    viewModel.contactSupport()
                } label: {
                    HStack {
                        Image(systemName: "questionmark.circle.fill")
                        Text("Contact Support")
                    }
                }
                .buttonStyle(.bordered)
                .padding(.bottom)
            }
            .padding(.top)
        }
        .navigationTitle("Order #\(viewModel.orderNumber)")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.startTracking()
        }
        .onDisappear {
            viewModel.stopTracking()
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView("Loading order...")
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(CornerRadius.medium)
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

    // MARK: - Map View
    private var mapView: some View {
        Map(
            position: $viewModel.cameraPosition,
            selection: $viewModel.selectedAnnotation
        ) {
            // Delivery Address Marker
            if let address = viewModel.deliveryAddress {
                Marker("Delivery", coordinate: address.coordinate)
                    .tint(.red)
            }

            // Courier Location Marker
            if let courierLocation = viewModel.courierLocation {
                Annotation("Courier", coordinate: courierLocation) {
                    CourierMarker(heading: viewModel.courierHeading)
                }
            }

            // Route (if available)
            if let route = viewModel.route {
                MapPolyline(route.polyline)
                    .stroke(.brandPrimary, lineWidth: 5)
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .overlay(alignment: .topTrailing) {
            Button {
                viewModel.centerOnCourier()
            } label: {
                Image(systemName: "location.fill")
                    .padding()
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .padding()
        }
    }
}

// MARK: - Courier Marker
struct CourierMarker: View {
    let heading: Double

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.brandPrimary)
                .frame(width: 40, height: 40)

            Image(systemName: "car.fill")
                .foregroundColor(.white)
                .rotationEffect(.degrees(heading))
        }
        .shadow(radius: 4)
    }
}

// MARK: - Order Status Timeline
struct OrderStatusTimeline: View {
    let statuses: [OrderStatusUpdate]
    let currentStatus: OrderStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Order Status")
                .font(.headline)
                .padding(.bottom, 16)

            ForEach(Array(statuses.enumerated()), id: \.element.id) { index, status in
                HStack(alignment: .top, spacing: 12) {
                    // Timeline Indicator
                    VStack(spacing: 0) {
                        Circle()
                            .fill(status.status == currentStatus ? Color.brandPrimary : Color.green)
                            .frame(width: 12, height: 12)

                        if index < statuses.count - 1 {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 2, height: 40)
                        }
                    }

                    // Status Details
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(status.status.displayName)
                                .font(.subheadline.weight(.medium))

                            if status.status == currentStatus {
                                Text("CURRENT")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(.brandPrimary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.brandPrimary.opacity(0.1))
                                    .cornerRadius(4)
                            }
                        }

                        if let message = status.message {
                            Text(message)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Text(status.formattedTime)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, index < statuses.count - 1 ? 16 : 0)

                    Spacer()
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(CornerRadius.medium)
    }
}

// MARK: - ETA Card
struct ETACard: View {
    let estimatedTime: Date
    let deliveryAddress: Address?

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "clock.fill")
                .font(.system(size: 40))
                .foregroundColor(.brandPrimary)

            VStack(alignment: .leading, spacing: 4) {
                Text("Estimated Arrival")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text(estimatedTime, style: .timer)
                    .font(.title2.bold())
                    .foregroundColor(.brandPrimary)

                if let address = deliveryAddress {
                    Text(address.shortAddress)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(CornerRadius.medium)
    }
}

// MARK: - Courier Info Card
struct CourierInfoCard: View {
    let courier: Courier
    let onMessage: () -> Void
    let onCall: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            // Courier Photo
            if let photoURL = courier.photoURL {
                AsyncImage(url: photoURL) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.2)
                }
                .frame(width: 60, height: 60)
                .clipShape(Circle())
            } else {
                ZStack {
                    Circle()
                        .fill(Color.brandPrimary.opacity(0.1))
                        .frame(width: 60, height: 60)

                    Image(systemName: "person.fill")
                        .font(.title2)
                        .foregroundColor(.brandPrimary)
                }
            }

            // Courier Details
            VStack(alignment: .leading, spacing: 4) {
                Text(courier.name)
                    .font(.body.weight(.medium))

                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)

                    Text(String(format: "%.1f", courier.rating))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text("\(courier.vehicleType) • \(courier.licensePlate)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Action Buttons
            VStack(spacing: 8) {
                Button(action: onCall) {
                    Image(systemName: "phone.fill")
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.green)
                        .clipShape(Circle())
                }

                Button(action: onMessage) {
                    Image(systemName: "message.fill")
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.blue)
                        .clipShape(Circle())
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(CornerRadius.medium)
    }
}

// MARK: - Order Item Tracking Row
struct OrderItemTrackingRow: View {
    let item: OrderItem

    var body: some View {
        HStack(spacing: 12) {
            // Product Image
            AsyncImage(url: item.imageURL) { image in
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
                Text(item.productName)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)

                if let variantSize = item.variantSize {
                    Text(variantSize)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text("Qty: \(item.quantity)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Price
            Text(String(format: "$%.2f", item.total))
                .font(.subheadline.weight(.medium))
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(CornerRadius.medium)
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        OrderTrackingView(orderId: "1")
    }
}
