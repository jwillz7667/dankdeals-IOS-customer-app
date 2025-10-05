//
//  User.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

struct User: Identifiable, Codable {
    let id: String
    var email: String
    var firstName: String?
    var lastName: String?
    var phone: String?
    var dateOfBirth: Date?
    var profileImage: String?
    var isEmailVerified: Bool
    var isPhoneVerified: Bool
    var isAgeVerified: Bool
    var preferences: UserPreferences
    var createdAt: Date
    var updatedAt: Date

    var fullName: String {
        if let firstName = firstName, let lastName = lastName {
            return "\(firstName) \(lastName)"
        } else if let firstName = firstName {
            return firstName
        } else if let lastName = lastName {
            return lastName
        }
        return "User"
    }

    var initials: String {
        let first = firstName?.first.map(String.init) ?? ""
        let last = lastName?.first.map(String.init) ?? ""
        return (first + last).uppercased()
    }

    var profileImageURL: URL? {
        guard let profileImage = profileImage else { return nil }
        return URL(string: profileImage)
    }

    var age: Int? {
        guard let dateOfBirth = dateOfBirth else { return nil }
        let calendar = Calendar.current
        let ageComponents = calendar.dateComponents([.year], from: dateOfBirth, to: Date())
        return ageComponents.year
    }

    var isEligible: Bool {
        guard let age = age else { return false }
        return age >= 21 && isAgeVerified
    }
}

struct UserPreferences: Codable {
    var preferredCategories: [ProductCategory]
    var preferredEffects: [ProductEffect]
    var notificationsEnabled: Bool
    var orderUpdatesEnabled: Bool
    var promotionsEnabled: Bool
    var emailNotificationsEnabled: Bool
    var smsNotificationsEnabled: Bool

    static let defaultPreferences = UserPreferences(
        preferredCategories: [],
        preferredEffects: [],
        notificationsEnabled: true,
        orderUpdatesEnabled: true,
        promotionsEnabled: true,
        emailNotificationsEnabled: true,
        smsNotificationsEnabled: true
    )
}

// MARK: - Sample Data

extension User {
    static let sample = User(
        id: "1",
        email: "john.doe@example.com",
        firstName: "John",
        lastName: "Doe",
        phone: "+1 (555) 123-4567",
        dateOfBirth: Calendar.current.date(byAdding: .year, value: -25, to: Date()),
        profileImage: nil,
        isEmailVerified: true,
        isPhoneVerified: true,
        isAgeVerified: true,
        preferences: .defaultPreferences,
        createdAt: Date().addingTimeInterval(-86400 * 30),
        updatedAt: Date()
    )
}
