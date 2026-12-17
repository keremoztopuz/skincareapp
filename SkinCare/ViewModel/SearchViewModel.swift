//
//  SearchViewModel.swift
//  SkinCare
//
//  Created by Kerem Öztopuz on 2.05.2026.
//

import Foundation
import SwiftUI
internal import Combine

class SearchViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var products: [Product] = []
    @Published var isLoading: Bool = false
    /// Set when the catalog fetch fails, so the tab can show a retry
    /// instead of a permanent, misleading "no products" state.
    @Published var loadFailed: Bool = false
    /// The message that matches the actual failure, not a blanket
    /// "check your connection".
    @Published var loadErrorMessage: String = AppStrings.internetConnectionRequired

    init() {
        Task {
            await fetchProducts()
        }
    }

    var filteredProducts: [Product] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return products }
        return products.filter { Self.matches($0, query: query) }
    }

    /// Name and brand alone missed the searches people actually make:
    /// "niacinamide", "güneş kremi", "yağlı cilt". Types are matched both by
    /// their catalogue key and by the name the user sees in their language.
    static func matches(_ product: Product, query: String) -> Bool {
        var fields: [String] = [product.name]
        if let brand = product.brand { fields.append(brand) }
        if let ingredients = product.activeIngredients { fields.append(ingredients) }
        if let type = product.productType {
            fields.append(type.replacingOccurrences(of: "_", with: " "))
            fields.append(AppStrings.localizedProductType(type))
        }
        for skinType in product.skinTypes ?? [] {
            fields.append(skinType)
            fields.append(AppStrings.localizedSkinType(skinType))
        }
        return fields.contains { $0.localizedStandardContains(query) }
    }

    @MainActor
    func fetchProducts() async {
        isLoading = true
        loadFailed = false
        do {
            self.products = try await CatalogueService.shared.fetchProducts()
        } catch {
            self.products = []
            self.loadFailed = true
            self.loadErrorMessage = AppStrings.loadFailureMessage(for: error)
            AppLog.error("Catalog fetch failed", error)
        }
        isLoading = false
    }
}
