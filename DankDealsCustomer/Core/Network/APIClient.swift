//
//  APIClient.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

actor APIClient {
    private let baseURL: String
    private let session: URLSession
    private var authToken: String?

    // Circuit Breaker State
    private var failureCount = 0
    private var lastFailureTime: Date?
    private let failureThreshold = 5
    private let resetTimeout: TimeInterval = 60 // 1 minute

    init(baseURL: String = ProcessInfo.processInfo.environment["API_BASE_URL"] ?? "https://api.dankdeals.com") {
        self.baseURL = baseURL
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: configuration)
    }

    // MARK: - Public Methods

    func setAuthToken(_ token: String?) {
        self.authToken = token
    }

    func request<T: Decodable>(_ endpoint: Endpoint, retryCount: Int = 3) async throws -> T {
        // Check circuit breaker
        try checkCircuitBreaker()

        var currentRetry = 0
        var lastError: NetworkError?

        while currentRetry < retryCount {
            do {
                let data = try await performRequest(endpoint)
                resetCircuitBreaker()
                return try decode(data)
            } catch let error as NetworkError {
                lastError = error

                // Only retry if error is retryable
                if error.isRetryable && currentRetry < retryCount - 1 {
                    currentRetry += 1
                    let delay = exponentialBackoff(retryCount: currentRetry)
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    continue
                } else {
                    recordFailure()
                    throw error
                }
            }
        }

        recordFailure()
        throw lastError ?? NetworkError.unknown(NSError(domain: "APIClient", code: -1))
    }

    func requestWithoutResponse(_ endpoint: Endpoint) async throws {
        try checkCircuitBreaker()
        _ = try await performRequest(endpoint)
        resetCircuitBreaker()
    }

    // MARK: - Private Methods

    private func performRequest(_ endpoint: Endpoint) async throws -> Data {
        guard var urlComponents = URLComponents(string: baseURL + endpoint.path) else {
            throw NetworkError.invalidURL
        }

        urlComponents.queryItems = endpoint.queryItems

        guard let url = urlComponents.url else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue

        // Add headers
        endpoint.headers?.forEach { request.addValue($0.value, forHTTPHeaderField: $0.key) }

        // Add auth token if available
        if let token = authToken {
            request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        // Add body if present
        if let body = endpoint.body {
            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                throw NetworkError.encodingError(error)
            }
        }

        // Perform request
        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            // Handle HTTP status codes
            switch httpResponse.statusCode {
            case 200...299:
                return data
            case 401:
                throw NetworkError.unauthorized
            case 403:
                throw NetworkError.forbidden
            case 404:
                throw NetworkError.notFound
            case 500...599:
                throw NetworkError.serverError(httpResponse.statusCode)
            default:
                // Try to decode API error
                if let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {
                    throw apiError.networkError
                }
                throw NetworkError.serverError(httpResponse.statusCode)
            }
        } catch let error as NetworkError {
            throw error
        } catch let error as URLError {
            if error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
                throw NetworkError.noInternetConnection
            } else if error.code == .timedOut {
                throw NetworkError.timeout
            }
            throw NetworkError.unknown(error)
        } catch {
            throw NetworkError.unknown(error)
        }
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingError(error)
        }
    }

    // MARK: - Circuit Breaker

    private func checkCircuitBreaker() throws {
        guard failureCount >= failureThreshold else { return }

        if let lastFailure = lastFailureTime,
           Date().timeIntervalSince(lastFailure) > resetTimeout {
            // Reset circuit breaker after timeout
            resetCircuitBreaker()
        } else {
            throw NetworkError.serverError(503) // Service unavailable
        }
    }

    private func recordFailure() {
        failureCount += 1
        lastFailureTime = Date()
    }

    private func resetCircuitBreaker() {
        failureCount = 0
        lastFailureTime = nil
    }

    // MARK: - Exponential Backoff

    private func exponentialBackoff(retryCount: Int) -> TimeInterval {
        let baseDelay: TimeInterval = 1.0
        let maxDelay: TimeInterval = 32.0
        let delay = min(baseDelay * pow(2.0, Double(retryCount - 1)), maxDelay)

        // Add jitter (random 0-25% of delay)
        let jitter = delay * Double.random(in: 0...0.25)
        return delay + jitter
    }
}
