//
//  HomeView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedProduct: Product?
    @State private var showCart = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    // Welcome Header
                    welcomeHeader

                    // Search Bar
                    searchBar

                    // Category Pills
                    categorySection

                    // Category Products (if category selected)
                    if viewModel.selectedCategory != nil {
                        categoryProductsSection
                    }

                    // Featured Products
                    featuredSection

                    // Popular Products Grid
                    popularSection
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.xxl)
            }
            .navigationTitle("DankDeals")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    IconButton(
                        icon: "cart.fill",
                        action: { showCart = true },
                        backgroundColor: .dankPrimary,
                        foregroundColor: .white
                    )
                }
            }
            .refreshable {
                await viewModel.refreshData()
            }
            .overlay {
                if viewModel.isLoading && viewModel.featuredProducts.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.ultraThinMaterial)
                }
            }
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                if let error = viewModel.errorMessage {
                    Text(error)
                }
            }
        }
        .sheet(item: $selectedProduct) { product in
            ProductDetailView(product: product)
        }
        .sheet(isPresented: $showCart) {
            CartView()
        }
        .sheet(isPresented: $viewModel.showSearch) {
            SearchView(initialQuery: viewModel.searchQuery)
        }
        .task {
            await viewModel.loadHomeData()
        }
    }

    // MARK: - View Components

    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Welcome back,")
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)

            Text(authManager.currentUser?.firstName ?? "Guest")
                .font(.displayMedium)
                .foregroundColor(.primaryText)
        }
        .padding(.top, Spacing.sm)
    }

    private var searchBar: some View {
        DankTextField(
            placeholder: "Search strains, edibles, vapes...",
            text: $viewModel.searchQuery,
            icon: "magnifyingglass"
        )
        .onTapGesture {
            viewModel.showSearch = true
        }
        .onSubmit {
            viewModel.performSearch()
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Categories")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(ProductCategory.allCases, id: \.self) { category in
                        CategoryPill(
                            category: category,
                            isSelected: viewModel.selectedCategory == category
                        ) {
                            Task {
                                await viewModel.selectCategory(category)
                            }
                        }
                    }
                }
            }
        }
    }

    private var categoryProductsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if let category = viewModel.selectedCategory {
                HStack {
                    Text(category.displayName)
                        .font(.headlineSmall)
                        .foregroundColor(.primaryText)

                    Spacer()

                    Button("Clear") {
                        Task {
                            await viewModel.selectCategory(category) // Toggle off
                        }
                    }
                    .font(.labelMedium)
                    .foregroundColor(.dankPrimary)
                }

                if viewModel.categoryProducts.isEmpty {
                    EmptyStateView(message: "No \(category.displayName.lowercased()) available")
                } else {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: Spacing.md) {
                        ForEach(viewModel.categoryProducts) { product in
                            ProductCard(product: product) {
                                selectedProduct = product
                            }
                        }
                    }
                }
            }
        }
    }

    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Text("Featured")
                    .font(.headlineSmall)
                    .foregroundColor(.primaryText)

                Spacer()

                Button("See All") {
                    // Navigate to browse with featured filter
                }
                .font(.labelMedium)
                .foregroundColor(.dankPrimary)
            }

            if viewModel.featuredProducts.isEmpty && !viewModel.isLoading {
                EmptyStateView(message: "No featured products")
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.md) {
                        ForEach(viewModel.featuredProducts) { product in
                            ProductCard(product: product) {
                                selectedProduct = product
                            }
                            .frame(width: 160)
                        }
                    }
                }
            }
        }
    }

    private var popularSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Popular Near You")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            if viewModel.popularProducts.isEmpty && !viewModel.isLoading {
                EmptyStateView(message: "No products available")
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: Spacing.md) {
                    ForEach(viewModel.popularProducts) { product in
                        ProductCard(product: product) {
                            selectedProduct = product
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Category Pill

struct CategoryPill: View {
    let category: ProductCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: category.icon)
                    .font(.labelSmall)

                Text(category.displayName)
                    .font(.labelMedium)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(isSelected ? Color.dankPrimary : Color.secondaryBackground)
            .foregroundColor(isSelected ? .white : .primaryText)
            .cornerRadius(CornerRadius.lg)
        }
    }
}

// MARK: - Empty State View

struct EmptyStateView: View {
    let message: String

    var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 48))
                .foregroundColor(.secondaryText)

            Text(message)
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
    }
}

#Preview {
    HomeView()
        .environmentObject(AuthManager.shared)
}
