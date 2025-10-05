//
//  FilterSheet.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct FilterSheet: View {
    @Binding var filters: ProductFilters
    let onApply: () -> Void

    @Environment(\.dismiss) var dismiss
    @State private var localFilters: ProductFilters

    init(filters: Binding<ProductFilters>, onApply: @escaping () -> Void) {
        self._filters = filters
        self.onApply = onApply
        self._localFilters = State(initialValue: filters.wrappedValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Categories
                Section("Category") {
                    ForEach(ProductCategory.allCases, id: \.self) { category in
                        Toggle(isOn: categoryBinding(for: category)) {
                            HStack(spacing: Spacing.sm) {
                                Image(systemName: category.icon)
                                    .foregroundColor(Color.categoryColor(for: category))
                                Text(category.displayName)
                            }
                        }
                    }
                }

                // Strain Type
                Section("Strain Type") {
                    Picker("Type", selection: $localFilters.strainType) {
                        Text("All").tag(Optional<StrainType>.none)
                        ForEach(StrainType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(Optional(type))
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // THC Content
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("THC: \(Int(localFilters.thcRange.lowerBound))% - \(Int(localFilters.thcRange.upperBound))%")
                            .font(.labelMedium)

                        RangeSliderView(
                            range: $localFilters.thcRange,
                            bounds: 0...100,
                            step: 5
                        )
                    }
                } header: {
                    Text("THC Content")
                }

                // CBD Content
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("CBD: \(Int(localFilters.cbdRange.lowerBound))% - \(Int(localFilters.cbdRange.upperBound))%")
                            .font(.labelMedium)

                        RangeSliderView(
                            range: $localFilters.cbdRange,
                            bounds: 0...50,
                            step: 5
                        )
                    }
                } header: {
                    Text("CBD Content")
                }

                // Price Range
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("$\(Int(localFilters.priceRange.lowerBound)) - $\(Int(localFilters.priceRange.upperBound))")
                            .font(.labelMedium)

                        RangeSliderView(
                            range: $localFilters.priceRange,
                            bounds: 0...500,
                            step: 10
                        )
                    }
                } header: {
                    Text("Price Range")
                }

                // Effects
                Section("Effects") {
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 100))
                    ], spacing: Spacing.sm) {
                        ForEach(ProductEffect.allCases, id: \.self) { effect in
                            EffectToggleChip(
                                effect: effect,
                                isSelected: localFilters.selectedEffects.contains(effect)
                            ) {
                                if localFilters.selectedEffects.contains(effect) {
                                    localFilters.selectedEffects.remove(effect)
                                } else {
                                    localFilters.selectedEffects.insert(effect)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") {
                        localFilters.reset()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        filters = localFilters
                        onApply()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func categoryBinding(for category: ProductCategory) -> Binding<Bool> {
        Binding(
            get: { localFilters.categories.contains(category) },
            set: { isSelected in
                if isSelected {
                    localFilters.categories.insert(category)
                } else {
                    localFilters.categories.remove(category)
                }
            }
        )
    }
}

// MARK: - Range Slider View

struct RangeSliderView: View {
    @Binding var range: ClosedRange<Double>
    let bounds: ClosedRange<Double>
    let step: Double

    var body: some View {
        VStack(spacing: Spacing.sm) {
            HStack(spacing: Spacing.md) {
                VStack(alignment: .leading) {
                    Text("Min")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                    Slider(
                        value: Binding(
                            get: { range.lowerBound },
                            set: { newValue in
                                let steppedValue = (newValue / step).rounded() * step
                                range = min(steppedValue, range.upperBound)...range.upperBound
                            }
                        ),
                        in: bounds,
                        step: step
                    )
                }

                VStack(alignment: .leading) {
                    Text("Max")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                    Slider(
                        value: Binding(
                            get: { range.upperBound },
                            set: { newValue in
                                let steppedValue = (newValue / step).rounded() * step
                                range = range.lowerBound...max(steppedValue, range.lowerBound)
                            }
                        ),
                        in: bounds,
                        step: step
                    )
                }
            }
        }
    }
}

// MARK: - Effect Toggle Chip

struct EffectToggleChip: View {
    let effect: ProductEffect
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: effect.icon)
                    .font(.caption)
                Text(effect.displayName)
                    .font(.labelSmall)
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(isSelected ? Color.dankPrimary : Color.secondaryBackground)
            .foregroundColor(isSelected ? .white : .primaryText)
            .cornerRadius(CornerRadius.md)
        }
    }
}

#Preview {
    FilterSheet(
        filters: .constant(ProductFilters()),
        onApply: {}
    )
}
