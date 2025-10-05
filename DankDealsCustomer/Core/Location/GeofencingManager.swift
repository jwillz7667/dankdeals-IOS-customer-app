//
//  GeofencingManager.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import CoreLocation
import UserNotifications

@MainActor
class GeofencingManager: NSObject, ObservableObject {
    static let shared = GeofencingManager()

    @Published var isNearDeliveryLocation = false
    @Published var activeGeofences: [String: CLCircularRegion] = [:]

    private let locationManager = CLLocationManager()
    private let notificationCenter = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        locationManager.delegate = self
    }

    // MARK: - Geofence Management

    func startMonitoring(for address: Address, radius: CLLocationDistance = 100, identifier: String) {
        let region = CLCircularRegion(
            center: address.coordinate,
            radius: radius,
            identifier: identifier
        )

        region.notifyOnEntry = true
        region.notifyOnExit = true

        locationManager.startMonitoring(for: region)
        activeGeofences[identifier] = region
    }

    func stopMonitoring(identifier: String) {
        if let region = activeGeofences[identifier] {
            locationManager.stopMonitoring(for: region)
            activeGeofences.removeValue(forKey: identifier)
        }
    }

    func stopAllMonitoring() {
        locationManager.monitoredRegions.forEach { region in
            locationManager.stopMonitoring(for: region)
        }
        activeGeofences.removeAll()
    }

    // MARK: - Delivery Tracking Geofence

    func setupDeliveryGeofence(deliveryAddress: Address, orderId: String) {
        // Create geofence with 100m radius around delivery location
        startMonitoring(
            for: deliveryAddress,
            radius: 100,
            identifier: "delivery_\(orderId)"
        )
    }

    func removeDeliveryGeofence(orderId: String) {
        stopMonitoring(identifier: "delivery_\(orderId)")
    }

    // MARK: - Notifications

    private func sendLocalNotification(title: String, body: String, identifier: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: nil // Immediate delivery
        )

        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to send notification: \(error)")
            }
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension GeofencingManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard let circularRegion = region as? CLCircularRegion else { return }

        print("✅ Entered region: \(region.identifier)")

        // Handle delivery geofence
        if region.identifier.starts(with: "delivery_") {
            Task { @MainActor in
                isNearDeliveryLocation = true

                sendLocalNotification(
                    title: "Driver Nearby!",
                    body: "Your DankDeals driver is approaching your location",
                    identifier: "driver_nearby_\(region.identifier)"
                )
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        guard let circularRegion = region as? CLCircularRegion else { return }

        print("❌ Exited region: \(region.identifier)")

        if region.identifier.starts(with: "delivery_") {
            Task { @MainActor in
                isNearDeliveryLocation = false
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        print("⚠️ Monitoring failed for region: \(region?.identifier ?? "unknown") - \(error.localizedDescription)")
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion) {
        print("📍 Started monitoring region: \(region.identifier)")
    }
}
