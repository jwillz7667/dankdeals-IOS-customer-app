//
//  LocationManager.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import CoreLocation
import Combine

@MainActor
class LocationManager: NSObject, ObservableObject {
    static let shared = LocationManager()

    @Published var currentLocation: CLLocation?
    @Published var currentAddress: Address?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isInDeliveryZone: Bool = false
    @Published var errorMessage: String?

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()

    // Delivery zone configuration (Minneapolis-St. Paul metro)
    private let deliveryCenter = CLLocationCoordinate2D(latitude: 44.9778, longitude: -93.2650)
    private let deliveryRadiusKm: Double = 50.0 // 50km radius

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 100 // Update every 100 meters
    }

    // MARK: - Public Methods

    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    func startUpdatingLocation() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            errorMessage = "Location permission not granted"
            return
        }

        locationManager.startUpdatingLocation()
    }

    func stopUpdatingLocation() {
        locationManager.stopUpdatingLocation()
    }

    func getCurrentLocation() async throws -> CLLocation {
        if let location = currentLocation {
            return location
        }

        // Request one-time location update
        return try await withCheckedThrowingContinuation { continuation in
            locationManager.requestLocation()

            // Set up timeout
            Task {
                try await Task.sleep(nanoseconds: 10_000_000_000) // 10 seconds
                if currentLocation == nil {
                    continuation.resume(throwing: LocationError.timeout)
                }
            }

            // Wait for location update (handled in delegate)
            Task {
                while currentLocation == nil {
                    try await Task.sleep(nanoseconds: 100_000_000) // 100ms
                }
                if let location = currentLocation {
                    continuation.resume(returning: location)
                }
            }
        }
    }

    func reverseGeocode(location: CLLocation) async throws -> Address {
        let placemarks = try await geocoder.reverseGeocodeLocation(location)

        guard let placemark = placemarks.first else {
            throw LocationError.geocodingFailed
        }

        let address = Address(
            id: UUID().uuidString,
            street: [placemark.subThoroughfare, placemark.thoroughfare]
                .compactMap { $0 }
                .joined(separator: " "),
            city: placemark.locality ?? "",
            state: placemark.administrativeArea ?? "",
            zipCode: placemark.postalCode ?? "",
            apartmentNumber: nil,
            deliveryInstructions: nil,
            isDefault: false,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude
        )

        currentAddress = address
        return address
    }

    func geocodeAddress(_ addressString: String) async throws -> CLLocation {
        let placemarks = try await geocoder.geocodeAddressString(addressString)

        guard let placemark = placemarks.first,
              let location = placemark.location else {
            throw LocationError.geocodingFailed
        }

        return location
    }

    func isLocationInDeliveryZone(_ location: CLLocation) -> Bool {
        let centerLocation = CLLocation(
            latitude: deliveryCenter.latitude,
            longitude: deliveryCenter.longitude
        )

        let distance = location.distance(from: centerLocation) / 1000 // Convert to km

        return distance <= deliveryRadiusKm
    }

    func checkDeliveryZone() {
        guard let location = currentLocation else { return }
        isInDeliveryZone = isLocationInDeliveryZone(location)
    }

    // MARK: - Distance Calculation

    func distanceFromCurrentLocation(to address: Address) -> CLLocationDistance? {
        guard let currentLocation = currentLocation else { return nil }

        let destination = CLLocation(
            latitude: address.latitude,
            longitude: address.longitude
        )

        return currentLocation.distance(from: destination)
    }

    func distanceString(to address: Address) -> String? {
        guard let distance = distanceFromCurrentLocation(to: address) else {
            return nil
        }

        let distanceKm = distance / 1000

        if distanceKm < 1 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.1f km", distanceKm)
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus

            switch authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                startUpdatingLocation()
            case .denied, .restricted:
                errorMessage = "Location access denied. Please enable in Settings."
            case .notDetermined:
                break
            @unknown default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        Task { @MainActor in
            currentLocation = location
            checkDeliveryZone()

            // Reverse geocode to get address
            Task {
                do {
                    _ = try await reverseGeocode(location: location)
                } catch {
                    errorMessage = "Failed to determine address"
                }
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            errorMessage = error.localizedDescription

            if let clError = error as? CLError {
                switch clError.code {
                case .denied:
                    errorMessage = "Location access denied"
                case .locationUnknown:
                    errorMessage = "Unable to determine location"
                default:
                    errorMessage = "Location error: \(clError.localizedDescription)"
                }
            }
        }
    }
}

// MARK: - Location Errors

enum LocationError: Error, LocalizedError {
    case permissionDenied
    case locationUnavailable
    case timeout
    case geocodingFailed
    case notInDeliveryZone

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Location permission denied. Please enable in Settings."
        case .locationUnavailable:
            return "Unable to determine your location"
        case .timeout:
            return "Location request timed out"
        case .geocodingFailed:
            return "Failed to determine address from location"
        case .notInDeliveryZone:
            return "Delivery is not available in your area"
        }
    }
}
