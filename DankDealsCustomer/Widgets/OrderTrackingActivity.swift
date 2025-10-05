//
//  OrderTrackingActivity.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/5/25.
//

import ActivityKit
import WidgetKit
import SwiftUI

// Note: OrderTrackingAttributes is defined in CheckoutViewModel.swift
// This file contains the Live Activity widget configuration

@available(iOS 16.1, *)
struct OrderTrackingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OrderTrackingAttributes.self) { context in
            // Lock Screen View
            LockScreenLiveActivityView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded View
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        Image(systemName: context.state.status.icon)
                            .foregroundColor(.green)
                            .font(.title3)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.state.status.displayName)
                                .font(.caption.bold())

                            if let courier = context.state.courierName {
                                Text(courier)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("ETA")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Text(context.state.estimatedDelivery, style: .timer)
                            .font(.caption.bold())
                            .foregroundColor(.green)
                    }
                }

                DynamicIslandExpandedRegion(.center) {
                    // Progress Bar
                    ProgressView(value: context.state.progressPercentage)
                        .tint(.green)
                        .padding(.horizontal)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 16) {
                        Link(destination: URL(string: "dankdeals://order/\(context.attributes.orderId)")!) {
                            Label("View", systemImage: "eye.fill")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)

                        if context.state.courierName != nil {
                            Link(destination: URL(string: "tel://")!) {
                                Label("Call", systemImage: "phone.fill")
                                    .font(.caption)
                            }
                            .foregroundColor(.green)
                        }
                    }
                    .padding(.top, 8)
                }
            } compactLeading: {
                // Compact Leading (Dynamic Island Left)
                Image(systemName: context.state.status.icon)
                    .foregroundColor(.green)
            } compactTrailing: {
                // Compact Trailing (Dynamic Island Right)
                Text(context.state.estimatedDelivery, style: .timer)
                    .font(.caption2.bold())
                    .foregroundColor(.green)
            } minimal: {
                // Minimal View (when multiple activities)
                Image(systemName: "leaf.fill")
                    .foregroundColor(.green)
            }
        }
    }
}

// MARK: - Lock Screen View
@available(iOS 16.1, *)
struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<OrderTrackingAttributes>

    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Order #\(context.attributes.orderNumber)")
                        .font(.caption.bold())

                    HStack(spacing: 4) {
                        Image(systemName: context.state.status.icon)
                            .font(.caption2)

                        Text(context.state.status.displayName)
                            .font(.caption)
                    }
                    .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("ETA")
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    Text(context.state.estimatedDelivery, style: .timer)
                        .font(.caption.bold())
                        .foregroundColor(.green)
                }
            }

            // Progress Bar
            ProgressView(value: context.state.progressPercentage)
                .tint(.green)

            // Courier Info
            if let courier = context.state.courierName {
                HStack {
                    Image(systemName: "car.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("\(courier) is delivering your order")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.9))
        .activitySystemActionForegroundColor(.white)
    }
}

// MARK: - Widget Bundle (Register all widgets)
// Note: @main is commented out to avoid conflicts with the main app
// In production, widgets should be in a separate widget extension target
@available(iOS 16.1, *)
struct DankDealsWidgets: WidgetBundle {
    var body: some Widget {
        OrderTrackingLiveActivity()
    }
}

// MARK: - Preview
@available(iOS 16.1, *)
#Preview("Lock Screen", as: .content, using: OrderTrackingAttributes.previewAttributes) {
    OrderTrackingLiveActivity()
} contentStates: {
    OrderTrackingAttributes.ContentState.confirmed
    OrderTrackingAttributes.ContentState.inTransit
    OrderTrackingAttributes.ContentState.nearby
}

@available(iOS 16.1, *)
extension OrderTrackingAttributes {
    static var previewAttributes: OrderTrackingAttributes {
        OrderTrackingAttributes(orderId: "123", orderNumber: "DD123456")
    }
}

@available(iOS 16.1, *)
extension OrderTrackingAttributes.ContentState {
    static var confirmed: OrderTrackingAttributes.ContentState {
        OrderTrackingAttributes.ContentState(
            status: .confirmed,
            estimatedDelivery: Date().addingTimeInterval(1800),
            courierName: nil,
            courierLocation: nil,
            progressPercentage: 0.2
        )
    }

    static var inTransit: OrderTrackingAttributes.ContentState {
        OrderTrackingAttributes.ContentState(
            status: .inTransit,
            estimatedDelivery: Date().addingTimeInterval(900),
            courierName: "John Smith",
            courierLocation: .init(latitude: 44.9778, longitude: -93.2650),
            progressPercentage: 0.7
        )
    }

    static var nearby: OrderTrackingAttributes.ContentState {
        OrderTrackingAttributes.ContentState(
            status: .nearby,
            estimatedDelivery: Date().addingTimeInterval(300),
            courierName: "John Smith",
            courierLocation: .init(latitude: 44.9778, longitude: -93.2650),
            progressPercentage: 0.85
        )
    }
}
