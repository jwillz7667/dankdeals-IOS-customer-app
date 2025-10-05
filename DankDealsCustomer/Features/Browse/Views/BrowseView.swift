//
//  BrowseView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct BrowseView: View {
    @StateObject private var viewModel: BrowseViewModel
    @State private var showFilters = false
    @State private var selectedProduct: Product?
    @Environment(\.dismiss) var dismiss

    init(category: ProductCategory? = nil) {
        _viewModel = StateObject(wrappedValue: BrowseViewModel(category: category))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter & Sort Bar
                filterSortBar

                // Products Grid
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: Spacing.md) {
                        ForEach(viewModel.filteredProducts) { product in
                            ProductCard(product: product) {
                                selectedProduct = product
                            }
                        }

                        // Load More
                        if viewModel.hasMorePages {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding()
                                .task {
                                    await viewModel.loadNextPage()
                                }
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await viewModel.refresh()
                }
            }
            .navigationTitle("Browse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showFilters) {
                FilterSheet(
                    filters: $viewModel.filters,
                    onApply: {
                        viewModel.applyFiltersAndSort()
                    }
                )
            }
            .sheet(item: $selectedProduct) { product in
                ProductDetailView(product: product)
            }
            .overlay {
                if viewModel.isLoading && viewModel.products.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.ultraThinMaterial)
                }
            }
            .task {
                if viewModel.products.isEmpty {
                    await viewModel.loadProducts()
                }
            }
        }
    }

    // MARK: - View Components

    private var filterSortBar: some View {
        HStack(spacing: Spacing.md) {
            Button {
                showFilters = true
            } label: {
                HStack(spacing: Spacing.xs) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                    Text("Filters")
                }
                .font(.labelMedium)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(Color.secondaryBackground)
                .foregroundColor(.primaryText)
                .cornerRadius(CornerRadius.md)
            }

            Menu {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Button {
                        viewModel.updateSort(option)
                    } label: {
                        HStack {
                            Text(option.rawValue)
                            if viewModel.sortOption == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: Spacing.xs) {
                    Image(systemName: "arrow.up.arrow.down")
                    Text(viewModel.sortOption.rawValue)
                }
                .font(.labelMedium)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(Color.secondaryBackground)
                .foregroundColor(.primaryText)
                .cornerRadius(CornerRadius.md)
            }

            Spacer()

            // Active filters count
            if hasActiveFilters {
                Text("\(activeFilterCount) filters")
                    .font(.labelSmall)
                    .foregroundColor(.dankPrimary)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(Color.background)
    }

    private var hasActiveFilters: Bool {
        !viewModel.filters.categories.isEmpty ||
        viewModel.filters.strainType != nil ||
        viewModel.filters.thcRange != 0...100 ||
        viewModel.filters.cbdRange != 0...50 ||
        viewModel.filters.priceRange != 0...500 ||
        !viewModel.filters.selectedEffects.isEmpty
    }

    private var activeFilterCount: Int {
        var count = 0
        if !viewModel.filters.categories.isEmpty { count += viewModel.filters.categories.count }
        if viewModel.filters.strainType != nil { count += 1 }
        if viewModel.filters.thcRange != 0...100 { count += 1 }
        if viewModel.filters.cbdRange != 0...50 { count += 1 }
        if viewModel.filters.priceRange != 0...500 { count += 1 }
        if !viewModel.filters.selectedEffects.isEmpty { count += viewModel.filters.selectedEffects.count }
        return count
    }
}

#Preview {
    BrowseView()
}
