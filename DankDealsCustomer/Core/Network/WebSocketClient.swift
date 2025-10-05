//
//  WebSocketClient.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

actor WebSocketClient {
    private var webSocketTask: URLSessionWebSocketTask?
    private let baseURL: String
    private var isConnected = false
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 5

    init(baseURL: String = ProcessInfo.processInfo.environment["WS_BASE_URL"] ?? "wss://api.dankdeals.com/ws") {
        self.baseURL = baseURL
    }

    // MARK: - Connection Management

    func connect(to path: String) async throws {
        guard !isConnected else { return }

        guard let url = URL(string: baseURL + path) else {
            throw NetworkError.invalidURL
        }

        let session = URLSession(configuration: .default)
        webSocketTask = session.webSocketTask(with: url)
        webSocketTask?.resume()
        isConnected = true
        reconnectAttempts = 0
    }

    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        isConnected = false
    }

    // MARK: - Messaging

    func send(_ message: String) async throws {
        guard isConnected, let task = webSocketTask else {
            throw NetworkError.noInternetConnection
        }

        try await task.send(.string(message))
    }

    func receive() async throws -> String {
        guard isConnected, let task = webSocketTask else {
            throw NetworkError.noInternetConnection
        }

        let message = try await task.receive()

        switch message {
        case .string(let text):
            return text
        case .data(let data):
            return String(data: data, encoding: .utf8) ?? ""
        @unknown default:
            throw NetworkError.invalidResponse
        }
    }

    // MARK: - Subscription Stream

    func subscribe<T: Decodable>(to channel: String) -> AsyncStream<T> {
        AsyncStream { continuation in
            Task {
                do {
                    try await connect(to: "/\(channel)")

                    // Send subscription message
                    let subscribeMessage = """
                    {"type": "subscribe", "channel": "\(channel)"}
                    """
                    try await send(subscribeMessage)

                    // Listen for messages
                    while isConnected {
                        let messageString = try await receive()

                        if let data = messageString.data(using: .utf8),
                           let decoded = try? JSONDecoder().decode(T.self, from: data) {
                            continuation.yield(decoded)
                        }
                    }
                } catch {
                    // Attempt reconnection with exponential backoff
                    await handleReconnection(channel: channel, continuation: continuation)
                }

                continuation.finish()
            }
        }
    }

    // MARK: - Reconnection Logic

    private func handleReconnection<T: Decodable>(
        channel: String,
        continuation: AsyncStream<T>.Continuation
    ) async {
        guard reconnectAttempts < maxReconnectAttempts else {
            continuation.finish()
            return
        }

        reconnectAttempts += 1
        let delay = exponentialBackoff(attempt: reconnectAttempts)

        do {
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            disconnect()
            try await connect(to: "/\(channel)")

            // Send subscription message again
            let subscribeMessage = """
            {"type": "subscribe", "channel": "\(channel)"}
            """
            try await send(subscribeMessage)
        } catch {
            await handleReconnection(channel: channel, continuation: continuation)
        }
    }

    private func exponentialBackoff(attempt: Int) -> TimeInterval {
        let baseDelay: TimeInterval = 1.0
        let maxDelay: TimeInterval = 32.0
        return min(baseDelay * pow(2.0, Double(attempt - 1)), maxDelay)
    }
}

// MARK: - Message Types

struct WebSocketMessage<T: Codable>: Codable {
    let type: String
    let channel: String?
    let data: T?
}

struct OrderUpdateMessage: Codable {
    let orderId: String
    let status: String
    let location: Location?
    let eta: Date?
    let courierName: String?

    struct Location: Codable {
        let latitude: Double
        let longitude: Double
        let heading: Double?
    }
}
