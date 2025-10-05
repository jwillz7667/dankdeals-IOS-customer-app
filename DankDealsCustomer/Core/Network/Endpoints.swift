//
//  Endpoints.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

protocol Endpoint {
    var path: String { get }
    var method: HTTPMethod { get }
    var headers: [String: String]? { get }
    var queryItems: [URLQueryItem]? { get }
    var body: Encodable? { get }
}

enum APIEndpoint: Endpoint {
    case fetchProducts(category: String?, limit: Int?, offset: Int?)
    case fetchProductDetail(id: String)
    case searchProducts(query: String, filters: [String: Any]?)
    case fetchCart
    case addToCart(productId: String, variantId: String?, quantity: Int)
    case updateCartItem(itemId: String, quantity: Int)
    case removeCartItem(itemId: String)
    case createOrder(cartId: String, addressId: String, paymentMethodId: String)
    case fetchOrders(status: String?)
    case fetchOrderDetail(id: String)
    case trackOrder(id: String)
    case fetchUserProfile
    case updateUserProfile(data: [String: Any])
    case fetchAddresses
    case addAddress(data: [String: Any])
    case updateAddress(id: String, data: [String: Any])
    case deleteAddress(id: String)

    var path: String {
        switch self {
        case .fetchProducts:
            return "/catalog"
        case .fetchProductDetail(let id):
            return "/catalog/\(id)"
        case .searchProducts:
            return "/catalog/search"
        case .fetchCart:
            return "/cart"
        case .addToCart:
            return "/cart"
        case .updateCartItem(let itemId, _):
            return "/cart/\(itemId)"
        case .removeCartItem(let itemId):
            return "/cart/\(itemId)"
        case .createOrder:
            return "/orders"
        case .fetchOrders:
            return "/orders"
        case .fetchOrderDetail(let id):
            return "/orders/\(id)"
        case .trackOrder(let id):
            return "/orders/\(id)/track"
        case .fetchUserProfile:
            return "/profile"
        case .updateUserProfile:
            return "/profile"
        case .fetchAddresses:
            return "/addresses"
        case .addAddress:
            return "/addresses"
        case .updateAddress(let id, _):
            return "/addresses/\(id)"
        case .deleteAddress(let id):
            return "/addresses/\(id)"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .fetchProducts, .fetchProductDetail, .searchProducts, .fetchCart,
             .fetchOrders, .fetchOrderDetail, .trackOrder, .fetchUserProfile, .fetchAddresses:
            return .get
        case .addToCart, .createOrder, .addAddress:
            return .post
        case .updateCartItem, .updateUserProfile, .updateAddress:
            return .patch
        case .removeCartItem, .deleteAddress:
            return .delete
        }
    }

    var headers: [String: String]? {
        return ["Content-Type": "application/json"]
    }

    var queryItems: [URLQueryItem]? {
        switch self {
        case .fetchProducts(let category, let limit, let offset):
            var items: [URLQueryItem] = []
            if let category = category {
                items.append(URLQueryItem(name: "category", value: category))
            }
            if let limit = limit {
                items.append(URLQueryItem(name: "limit", value: String(limit)))
            }
            if let offset = offset {
                items.append(URLQueryItem(name: "offset", value: String(offset)))
            }
            return items.isEmpty ? nil : items

        case .searchProducts(let query, _):
            return [URLQueryItem(name: "q", value: query)]

        case .fetchOrders(let status):
            if let status = status {
                return [URLQueryItem(name: "status", value: status)]
            }
            return nil

        default:
            return nil
        }
    }

    var body: Encodable? {
        switch self {
        case .addToCart(let productId, let variantId, let quantity):
            return AddToCartRequest(productId: productId, variantId: variantId, quantity: quantity)
        case .updateCartItem(_, let quantity):
            return UpdateCartItemRequest(quantity: quantity)
        case .createOrder(let cartId, let addressId, let paymentMethodId):
            return CreateOrderRequest(cartId: cartId, addressId: addressId, paymentMethodId: paymentMethodId)
        default:
            return nil
        }
    }
}

// Request Models
struct AddToCartRequest: Encodable {
    let productId: String
    let variantId: String?
    let quantity: Int
}

struct UpdateCartItemRequest: Encodable {
    let quantity: Int
}

struct CreateOrderRequest: Encodable {
    let cartId: String
    let addressId: String
    let paymentMethodId: String
}
