//
//  SearchView.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import SwiftUI

struct SearchView: View {
    @StateObject private var viewModel: SearchViewModel
    @State private var selectedProduct: Product?
    @Environment(\.dismiss) var dismiss
    @FocusState private var isSearchFocused: Bool

    init(initialQuery: String = "") {
        _viewModel = StateObject(wrappedValue: SearchViewModel(initialQuery: initialQuery))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                searchBar

                // Content
                if viewModel.searchQuery.isEmpty {
                    searchHistoryView
                } else if viewModel.isSearching {
                    loadingView
                } else if viewModel.searchResults.isEmpty {
                    emptyResultsView
                } else {
                    resultsView
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $selectedProduct) { product in
                ProductDetailView(product: product)
            }
            .onAppear {
                isSearchFocused = true
            }
        }
    }

    // MARK: - View Components

    private var searchBar: some View {
        HStack(spacing: Spacing.sm) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondaryText)

                TextField("Search strains, edibles, vapes...", text: $viewModel.searchQuery)
                    .focused($isSearchFocused)
                    .submitLabel(.search)
                    .onSubmit {
                        Task {
                            await viewModel.search()
                        }
                    }
                    .onChange(of: viewModel.searchQuery) { _, newValue in
                        Task {
                            await viewModel.search()
                        }
                    }

                if !viewModel.searchQuery.isEmpty {
                    Button {
                        viewModel.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondaryText)
                    }
                }
            }
            .padding(Spacing.sm)
            .background(Color.secondaryBackground)
            .cornerRadius(CornerRadius.md)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(Color.background)
    }

    private var searchHistoryView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.md) {
                if !viewModel.searchHistory.isEmpty {
                    HStack {
                        Text("Recent Searches")
                            .font(.headlineSmall)
                            .foregroundColor(.primaryText)

                        Spacer()

                        Button("Clear") {
                            viewModel.clearHistory()
                        }
                        .font(.labelMedium)
                        .foregroundColor(.dankPrimary)
                    }

                    VStack(spacing: Spacing.xs) {
                        ForEach(viewModel.searchHistory, id: \.self) { query in
                            HStack {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundColor(.secondaryText)

                                Text(query)
                                    .font(.bodyMedium)
                                    .foregroundColor(.primaryText)

                                Spacer()

                                Button {
                                    viewModel.removeFromHistory(query)
                                } label: {
                                    Image(systemName: "xmark")
                                        .foregroundColor(.secondaryText)
                                }
                            }
                            .padding(Spacing.sm)
                            .background(Color.secondaryBackground)
                            .cornerRadius(CornerRadius.sm)
                            .onTapGesture {
                                viewModel.selectSuggestion(query)
                            }
                        }
                    }
                }

                // Popular searches (could be fetched from API)
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("Popular Searches")
                        .font(.headlineSmall)
                        .foregroundColor(.primaryText)

                    FlowLayout(spacing: Spacing.xs) {
                        ForEach(popularSearches, id: \.self) { search in
                            Button(search) {
                                viewModel.selectSuggestion(search)
                            }
                            .font(.labelMedium)
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(Color.dankPrimary.opacity(0.1))
                            .foregroundColor(.dankPrimary)
                            .cornerRadius(CornerRadius.lg)
                        }
                    }
                }
            }
            .padding(Spacing.md)
        }
    }

    private var resultsView: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: Spacing.md) {
                ForEach(viewModel.searchResults) { product in
                    ProductCard(product: product) {
                        selectedProduct = product
                    }
                }
            }
            .padding(Spacing.md)
        }
    }

    private var loadingView: some View {
        VStack(spacing: Spacing.md) {
            ProgressView()
            Text("Searching...")
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyResultsView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(.secondaryText)

            Text("No results for \"\(viewModel.searchQuery)\"")
                .font(.headlineSmall)
                .foregroundColor(.primaryText)

            Text("Try searching for different keywords")
                .font(.bodyMedium)
                .foregroundColor(.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private let popularSearches = [
        "Blue Dream",
        "Edibles",
        "Vapes",
        "Indica",
        "Sativa",
        "CBD",
        "Pre-Rolls"
    ]
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let width = proposal.replacingUnspecifiedDimensions().width
        let height = rows.reduce(0) { $0 + $1.maxHeight } + CGFloat(max(0, rows.count - 1)) * spacing
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY

        for row in rows {
            var x = bounds.minX

            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: .unspecified)
                x += size.width + spacing
            }

            y += row.maxHeight + spacing
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [(indices: [Int], maxHeight: CGFloat)] {
        let width = proposal.replacingUnspecifiedDimensions().width
        var rows: [(indices: [Int], maxHeight: CGFloat)] = []
        var currentRow: [Int] = []
        var currentWidth: CGFloat = 0
        var currentMaxHeight: CGFloat = 0

        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)

            if currentWidth + size.width + (currentRow.isEmpty ? 0 : spacing) > width && !currentRow.isEmpty {
                rows.append((indices: currentRow, maxHeight: currentMaxHeight))
                currentRow = [index]
                currentWidth = size.width
                currentMaxHeight = size.height
            } else {
                currentRow.append(index)
                currentWidth += size.width + (currentRow.count > 1 ? spacing : 0)
                currentMaxHeight = max(currentMaxHeight, size.height)
            }
        }

        if !currentRow.isEmpty {
            rows.append((indices: currentRow, maxHeight: currentMaxHeight))
        }

        return rows
    }
}

#Preview {
    SearchView()
}
