//
//  OrderTrackingViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import Foundation
import SwiftUI
import MapKit
import ActivityKit
import CoreLocation

@MainActor
class OrderTrackingViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentStatus: OrderStatus = .confirmed
    @Published var statusHistory: [OrderStatusUpdate] = []
    @Published var estimatedDelivery: Date?
    @Published var courier: Courier?
    @Published var courierLocation: CLLocationCoordinate2D?
    @Published var courierHeading: Double = 0
    @Published var deliveryAddress: Address?
    @Published var orderItems: [OrderItem] = []
    @Published var orderNumber: String = ""
    @Published var cameraPosition: MapCameraPosition = .automatic
    @Published var selectedAnnotation: String?
    @Published var route: MKRoute?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false

    // MARK: - Properties
    private let orderId: String
    private let orderRepository: OrderRepository
    private var webSocketClient: WebSocketClient?
    private var activity: Activity<OrderTrackingAttributes>?
    private var updateTask: Task<Void, Never>?

    // MARK: - Initialization
    init(orderId: String) {
        self.orderId = orderId
        self.orderRepository = OrderRepository()
    }

    // MARK: - Public Methods
    func startTracking() async {
        isLoading = true
        defer { isLoading = false }

        // Load initial order data
        await loadOrderDetails()

        // Connect to WebSocket for real-time updates
        await connectToRealTimeUpdates()

        // Start Live Activity (iOS 16.1+)
        if #available(iOS 16.1, *) {
            await startLiveActivity()
        }

        // Update camera position
        updateCameraPosition()
    }

    func stopTracking() {
        updateTask?.cancel()

        Task {
            await webSocketClient?.disconnect()
        }

        // End Live Activity
        if #available(iOS 16.1, *) {
            Task {
                await endLiveActivity()
            }
        }
    }

    func centerOnCourier() {
        if let courierLoc = courierLocation {
            withAnimation {
                cameraPosition = .region(MKCoordinateRegion(
                    center: courierLoc,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                ))
            }
        }
    }

    func messageCourier() {
        // In production, open messaging interface
        print("📱 Message courier: \(courier?.name ?? "Unknown")")
    }

    func callCourier() {
        guard let courier = courier, let url = URL(string: "tel://\(courier.phone.filter { $0.isNumber })") else {
            return
        }

        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    func contactSupport() {
        // In production, open support chat or phone
        print("🆘 Contact support for order: \(orderNumber)")
    }

    // MARK: - Private Methods
    private func loadOrderDetails() async {
        do {
            // Fetch active order or specific order
            let order: Order
            if let activeOrder = try await orderRepository.fetchActiveOrder() {
                order = activeOrder
            } else {
                // In production, fetch by orderId
                // For now, use sample data
                order = .sample
            }

            // Update state
            orderNumber = order.orderNumber
            currentStatus = order.status
            statusHistory = order.statusHistory
            estimatedDelivery = order.estimatedDelivery
            courier = order.courier
            deliveryAddress = order.deliveryAddress
            orderItems = order.items
            courierLocation = order.courier?.currentLocation?.coordinate
            courierHeading = order.courier?.currentLocation?.heading ?? 0

            // Calculate route if courier location is available
            if let courierLoc = courierLocation, let deliveryAddr = deliveryAddress {
                await calculateRoute(from: courierLoc, to: deliveryAddr.coordinate)
            }

        } catch {
            errorMessage = "Failed to load order: \(error.localizedDescription)"
            showError = true
        }
    }

    private func connectToRealTimeUpdates() async {
        // Initialize WebSocket client
        webSocketClient = WebSocketClient()

        // Subscribe to order updates
        updateTask = Task {
            guard let client = webSocketClient else { return }

            // In production, subscribe to actual WebSocket channel
            // For now, simulate updates
            await simulateRealTimeUpdates()
        }
    }

    private func simulateRealTimeUpdates() async {
        // Simulate real-time updates for demo purposes
        // In production, this would be replaced with actual WebSocket subscription

        for await _ in Timer.publish(every: 10, on: .main, in: .common).autoconnect().values {
            // Simulate courier movement
            if let currentLoc = courierLocation, let destLoc = deliveryAddress?.coordinate {
                // Move courier slightly towards destination
                let latDiff = (destLoc.latitude - currentLoc.latitude) * 0.1
                let lonDiff = (destLoc.longitude - currentLoc.longitude) * 0.1

                courierLocation = CLLocationCoordinate2D(
                    latitude: currentLoc.latitude + latDiff,
                    longitude: currentLoc.longitude + lonDiff
                )

                // Calculate heading
                courierHeading = calculateHeading(from: currentLoc, to: courierLocation!)

                // Update route
                await calculateRoute(from: courierLocation!, to: destLoc)

                // Update Live Activity
                if #available(iOS 16.1, *) {
                    await updateLiveActivity()
                }
            }
        }
    }

    private func calculateRoute(from source: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) async {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: source))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .automobile

        let directions = MKDirections(request: request)

        do {
            let response = try await directions.calculate()
            route = response.routes.first
        } catch {
            print("❌ Failed to calculate route: \(error.localizedDescription)")
        }
    }

    private func calculateHeading(from source: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> Double {
        let lat1 = source.latitude * .pi / 180
        let lon1 = source.longitude * .pi / 180
        let lat2 = destination.latitude * .pi / 180
        let lon2 = destination.longitude * .pi / 180

        let dLon = lon2 - lon1

        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let heading = atan2(y, x) * 180 / .pi

        return (heading + 360).truncatingRemainder(dividingBy: 360)
    }

    private func updateCameraPosition() {
        guard let courierLoc = courierLocation, let destLoc = deliveryAddress?.coordinate else {
            if let destLoc = deliveryAddress?.coordinate {
                cameraPosition = .region(MKCoordinateRegion(
                    center: destLoc,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                ))
            }
            return
        }

        // Calculate region that includes both courier and destination
        let minLat = min(courierLoc.latitude, destLoc.latitude)
        let maxLat = max(courierLoc.latitude, destLoc.latitude)
        let minLon = min(courierLoc.longitude, destLoc.longitude)
        let maxLon = max(courierLoc.longitude, destLoc.longitude)

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )

        let span = MKCoordinateSpan(
            latitudeDelta: (maxLat - minLat) * 1.5,
            longitudeDelta: (maxLon - minLon) * 1.5
        )

        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }

    // MARK: - Live Activities (iOS 16.1+)
    @available(iOS 16.1, *)
    private func startLiveActivity() async {
        let attributes = OrderTrackingAttributes(
            orderId: orderId,
            orderNumber: orderNumber
        )

        let state = OrderTrackingAttributes.ContentState(
            status: currentStatus,
            estimatedDelivery: estimatedDelivery ?? Date().addingTimeInterval(1800),
            courierName: courier?.name,
            courierLocation: courierLocation,
            progressPercentage: currentStatus.progressPercentage
        )

        do {
            activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            print("✅ Live Activity started: \(activity?.id ?? "unknown")")
        } catch {
            print("❌ Failed to start Live Activity: \(error.localizedDescription)")
        }
    }

    @available(iOS 16.1, *)
    private func updateLiveActivity() async {
        guard let activity = activity else { return }

        let state = OrderTrackingAttributes.ContentState(
            status: currentStatus,
            estimatedDelivery: estimatedDelivery ?? Date().addingTimeInterval(1800),
            courierName: courier?.name,
            courierLocation: courierLocation,
            progressPercentage: currentStatus.progressPercentage
        )

        await activity.update(
            ActivityContent(state: state, staleDate: nil)
        )
    }

    @available(iOS 16.1, *)
    private func endLiveActivity() async {
        guard let activity = activity else { return }

        let state = OrderTrackingAttributes.ContentState(
            status: .delivered,
            estimatedDelivery: Date(),
            courierName: courier?.name,
            courierLocation: courierLocation,
            progressPercentage: 1.0
        )

        await activity.end(
            ActivityContent(state: state, staleDate: nil),
            dismissalPolicy: .default
        )

        self.activity = nil
    }
}
