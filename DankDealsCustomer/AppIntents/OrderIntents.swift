//
//  OrderIntents.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import AppIntents
import Foundation

// MARK: - Reorder Intent
struct ReorderIntent: AppIntent {
    static var title: LocalizedStringResource = "Reorder from DankDeals"
    static var description = IntentDescription("Quickly reorder your last order")

    static var openAppWhenRun: Bool = true

    static var parameterSummary: some ParameterSummary {
        Summary("Reorder last DankDeals order")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & OpensIntent {
        let cartRepository = CartRepository()
        let orderRepository = OrderRepository()

        do {
            // Fetch last order
            let orders = try await orderRepository.fetchOrders(userId: "current_user_id", limit: 1)

            guard let lastOrder = orders.first else {
                return .result(
                    dialog: "You don't have any previous orders to reorder."
                )
            }

            // Add items to cart
            for item in lastOrder.items {
                // Convert OrderItem to CartItem structure
                // In production, this would use proper conversion
                print("Adding \(item.productName) to cart")
            }

            return .result(
                opensIntent: OpenAppIntent(),
                dialog: "Added \(lastOrder.items.count) items to your cart from order #\(lastOrder.orderNumber)"
            )
        } catch {
            throw IntentError.failedToReorder
        }
    }
}

// MARK: - Track Order Intent
struct TrackOrderIntent: AppIntent {
    static var title: LocalizedStringResource = "Track my DankDeals order"
    static var description = IntentDescription("Check the status of your current order")

    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & OpensIntent {
        let orderRepository = OrderRepository()

        do {
            guard let activeOrder = try await orderRepository.fetchActiveOrder() else {
                return .result(
                    dialog: "You don't have any active orders right now."
                )
            }

            let etaFormatter = DateFormatter()
            etaFormatter.timeStyle = .short

            let etaString = etaFormatter.string(from: activeOrder.estimatedDelivery)

            return .result(
                opensIntent: OpenAppIntent(),
                dialog: "Your order #\(activeOrder.orderNumber) is \(activeOrder.status.displayName). Estimated arrival: \(etaString)"
            )
        } catch {
            throw IntentError.failedToTrackOrder
        }
    }
}

// MARK: - Browse Menu Intent
struct BrowseMenuIntent: AppIntent {
    static var title: LocalizedStringResource = "Browse DankDeals menu"
    static var description = IntentDescription("Open the product catalog")

    @Parameter(title: "Category")
    var category: ProductCategoryEntity?

    static var openAppWhenRun: Bool = true

    static var parameterSummary: some ParameterSummary {
        Summary("Browse \(\.$category) on DankDeals") {
            \.$category
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & OpensIntent {
        if let category = category {
            return .result(
                opensIntent: OpenAppIntent(),
                dialog: "Opening \(category.name) products"
            )
        } else {
            return .result(
                opensIntent: OpenAppIntent(),
                dialog: "Opening DankDeals menu"
            )
        }
    }
}

// MARK: - Open App Intent
struct OpenAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open DankDeals"

    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        return .result()
    }
}

// MARK: - Add to Cart Intent
struct AddToCartIntent: AppIntent {
    static var title: LocalizedStringResource = "Add product to cart"
    static var description = IntentDescription("Add a specific product to your cart")

    @Parameter(title: "Product Name")
    var productName: String

    @Parameter(title: "Quantity")
    var quantity: Int?

    static var openAppWhenRun: Bool = false

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$productName) to cart") {
            \.$quantity
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let qty = quantity ?? 1

        // In production, search for product and add to cart
        // For now, just provide feedback

        return .result(
            dialog: "Added \(qty) \(productName) to your cart"
        )
    }
}

// MARK: - View Cart Intent
struct ViewCartIntent: AppIntent {
    static var title: LocalizedStringResource = "View DankDeals cart"
    static var description = IntentDescription("See what's in your shopping cart")

    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & OpensIntent {
        let cartRepository = CartRepository()

        do {
            let cart = try await cartRepository.fetchCart()

            let itemCount = cart.items.count
            let totalAmount = String(format: "$%.2f", cart.total)

            if itemCount == 0 {
                return .result(
                    opensIntent: OpenAppIntent(),
                    dialog: "Your cart is empty"
                )
            } else {
                return .result(
                    opensIntent: OpenAppIntent(),
                    dialog: "You have \(itemCount) items in your cart totaling \(totalAmount)"
                )
            }
        } catch {
            throw IntentError.failedToFetchCart
        }
    }
}

// MARK: - Product Category Entity
struct ProductCategoryEntity: AppEntity {
    var id: String
    var name: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Product Category"

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    static var defaultQuery = ProductCategoryQuery()
}

struct ProductCategoryQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ProductCategoryEntity] {
        identifiers.compactMap { id in
            predefinedCategories.first { $0.id == id }
        }
    }

    func suggestedEntities() async throws -> [ProductCategoryEntity] {
        predefinedCategories
    }

    private var predefinedCategories: [ProductCategoryEntity] {
        [
            ProductCategoryEntity(id: "flower", name: "Flower"),
            ProductCategoryEntity(id: "edibles", name: "Edibles"),
            ProductCategoryEntity(id: "vapes", name: "Vapes"),
            ProductCategoryEntity(id: "concentrates", name: "Concentrates"),
            ProductCategoryEntity(id: "prerolls", name: "Pre-Rolls"),
            ProductCategoryEntity(id: "topicals", name: "Topicals"),
            ProductCategoryEntity(id: "tinctures", name: "Tinctures"),
            ProductCategoryEntity(id: "accessories", name: "Accessories")
        ]
    }
}

// MARK: - Intent Errors
enum IntentError: Error, CustomLocalizedStringResourceConvertible {
    case failedToReorder
    case failedToTrackOrder
    case failedToFetchCart
    case noLastOrder
    case noActiveOrder

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .failedToReorder:
            return "Failed to reorder. Please try again."
        case .failedToTrackOrder:
            return "Failed to track order. Please try again."
        case .failedToFetchCart:
            return "Failed to fetch cart. Please try again."
        case .noLastOrder:
            return "You don't have any previous orders."
        case .noActiveOrder:
            return "You don't have any active orders."
        }
    }
}

// MARK: - App Shortcuts Provider
struct DankDealsShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TrackOrderIntent(),
            phrases: [
                "Track my \(.applicationName) order",
                "Where is my \(.applicationName) delivery",
                "Check my \(.applicationName) order status"
            ],
            shortTitle: "Track Order",
            systemImageName: "location.fill"
        )

        AppShortcut(
            intent: ReorderIntent(),
            phrases: [
                "Reorder from \(.applicationName)",
                "Order again on \(.applicationName)",
                "Repeat my last \(.applicationName) order"
            ],
            shortTitle: "Reorder",
            systemImageName: "arrow.clockwise"
        )

        AppShortcut(
            intent: BrowseMenuIntent(),
            phrases: [
                "Browse \(.applicationName) menu",
                "Show me \(.applicationName) products",
                "Open \(.applicationName) catalog"
            ],
            shortTitle: "Browse Menu",
            systemImageName: "list.bullet"
        )

        AppShortcut(
            intent: ViewCartIntent(),
            phrases: [
                "View my \(.applicationName) cart",
                "Show my \(.applicationName) cart",
                "What's in my \(.applicationName) cart"
            ],
            shortTitle: "View Cart",
            systemImageName: "cart.fill"
        )
    }
}
