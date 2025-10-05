//
//  SearchViewModel.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//

import Foundation

@MainActor
class SearchViewModel: ObservableObject {
    @Published var searchQuery = ""
    @Published var searchResults: [Product] = []
    @Published var searchHistory: [String] = []
    @Published var isSearching = false
    @Published var errorMessage: String?

    private let productRepository: ProductRepository
    private let userDefaults = UserDefaultsManager.shared
    private var searchTask: Task<Void, Never>?

    init(
        initialQuery: String = "",
        productRepository: ProductRepository = ProductRepository()
    ) {
        self.productRepository = productRepository
        self.searchQuery = initialQuery
        self.searchHistory = userDefaults.searchHistory
    }

    // MARK: - Search

    func search() async {
        guard !searchQuery.isEmpty else {
            searchResults = []
            return
        }

        // Cancel previous search
        searchTask?.cancel()

        searchTask = Task {
            // Debounce: wait 300ms before searching
            try? await Task.sleep(nanoseconds: 300_000_000)

            guard !Task.isCancelled else { return }

            isSearching = true
            errorMessage = nil

            do {
                searchResults = try await productRepository.searchProducts(
                    query: searchQuery,
                    filters: nil
                )

                // Add to search history
                if !searchResults.isEmpty {
                    addToHistory(searchQuery)
                }
            } catch {
                errorMessage = error.localizedDescription
                print("❌ Search error: \(error)")
            }

            isSearching = false
        }
    }

    func selectSuggestion(_ suggestion: String) {
        searchQuery = suggestion
        Task {
            await search()
        }
    }

    // MARK: - Search History

    private func addToHistory(_ query: String) {
        userDefaults.addToSearchHistory(query)
        searchHistory = userDefaults.searchHistory
    }

    func clearHistory() {
        userDefaults.clearSearchHistory()
        searchHistory = []
    }

    func removeFromHistory(_ query: String) {
        var history = userDefaults.searchHistory
        history.removeAll { $0 == query }
        searchHistory = history
    }
}
