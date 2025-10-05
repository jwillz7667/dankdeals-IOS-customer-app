//
//  Address.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation
import CoreLocation

struct Address: Identifiable, Codable, Hashable {
    let id: String
    var street: String
    var city: String
    var state: String
    var zipCode: String
    var apartmentNumber: String?
    var deliveryInstructions: String?
    var isDefault: Bool
    var latitude: Double
    var longitude: Double

    var fullAddress: String {
        var components: [String] = [street]

        if let apartment = apartmentNumber, !apartment.isEmpty {
            components.append("Apt \(apartment)")
        }

        components.append("\(city), \(state) \(zipCode)")

        return components.joined(separator: ", ")
    }

    var shortAddress: String {
        var components: [String] = [street]

        if let apartment = apartmentNumber, !apartment.isEmpty {
            components.append("Apt \(apartment)")
        }

        return components.joined(separator: ", ")
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }
}

// MARK: - Sample Data

extension Address {
    static let sample = Address(
        id: "1",
        street: "123 Main Street",
        city: "Minneapolis",
        state: "MN",
        zipCode: "55401",
        apartmentNumber: "4B",
        deliveryInstructions: "Ring doorbell twice",
        isDefault: true,
        latitude: 44.9778,
        longitude: -93.2650
    )

    static let sample2 = Address(
        id: "2",
        street: "456 Oak Avenue",
        city: "St. Paul",
        state: "MN",
        zipCode: "55102",
        apartmentNumber: nil,
        deliveryInstructions: "Leave at door",
        isDefault: false,
        latitude: 44.9537,
        longitude: -93.0900
    )
}
