//
//  NetworkError.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

enum NetworkError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case forbidden
    case notFound
    case serverError(Int)
    case decodingError(Error)
    case encodingError(Error)
    case noData
    case timeout
    case noInternetConnection
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .unauthorized:
            return "Unauthorized. Please log in again."
        case .forbidden:
            return "Access forbidden"
        case .notFound:
            return "Resource not found"
        case .serverError(let code):
            return "Server error (\(code))"
        case .decodingError:
            return "Failed to decode response"
        case .encodingError:
            return "Failed to encode request"
        case .noData:
            return "No data received"
        case .timeout:
            return "Request timed out"
        case .noInternetConnection:
            return "No internet connection"
        case .unknown(let error):
            return "Unknown error: \(error.localizedDescription)"
        }
    }

    var isRetryable: Bool {
        switch self {
        case .timeout, .noInternetConnection, .serverError:
            return true
        default:
            return false
        }
    }
}

// API Error Response Model
struct APIErrorResponse: Codable {
    let code: String
    let message: String
    let retryable: Bool?
    let userMessage: String?

    var networkError: NetworkError {
        if code == "UNAUTHORIZED" {
            return .unauthorized
        } else if code == "FORBIDDEN" {
            return .forbidden
        } else if code == "NOT_FOUND" {
            return .notFound
        }
        return .unknown(NSError(domain: "APIError", code: -1, userInfo: [NSLocalizedDescriptionKey: message]))
    }
}
