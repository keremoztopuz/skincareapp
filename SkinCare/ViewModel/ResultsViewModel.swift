//
//  ResultsViewModel.swift
//  SkinCare
//
//  Created by Kerem Öztopuz on 23.03.2026.
//

import Foundation
import SwiftUI
internal import Combine

class ResultsViewModel: ObservableObject {
    // MARK: - Properties
    private var productsByCondition: [String: [Product]] = [:]
    @Published var record: AnalysisRecord?
    @Published var recommendation: [String] = []
    /// The same advice with the condition each line answers, so the view
    /// can hold back lines for readings the free tier does not show.
    @Published var advice: [AdviceLine] = []

    struct AdviceLine: Identifiable, Equatable {
        let key: String
        let text: String
        var id: String { key }
    }
    @Published var recommendProduct: [Product] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    /// True when no condition crossed its threshold and the list below is the
    /// everyday routine rather than an answer to a problem. The section title
    /// should say so — these products are not "for" anything the scan found.
    @Published var isGeneralCare: Bool = false

    /// True when the screen shows a stored record from history. Routine
    /// suggestions belong to a fresh scan only — regenerating them on every
    /// history visit re-creates suggestion rows and inflates the badge on
    /// Home.
    private let isHistorical: Bool

    // MARK: - Initialization
    init(record: AnalysisRecord?, isHistorical: Bool = false) {
        self.record = record
        self.isHistorical = isHistorical
        Task {
            await generateRecommendations()
        }
    }

    //MARK: Personalized recommendations algorithm

    @MainActor
    func generateRecommendations() async {
        guard let record = self.record else {
            recommendation = [String(localized: "recommendation_keep_hydrated")]
            advice = [AdviceLine(key: "general", text: recommendation[0])]
            // No record, no products: leave isLoading false so the view can
            // show its empty state instead of a spinner that never resolves.
            return
        }

        isLoading = true

        let conditions = ConditionDetector.activeConditions(from: record)
        advice = adviceLines(for: conditions, record: record)
        recommendation = advice.map(\.text)

        await fetchRecommendedProducts()

        if !isHistorical {
            let skinType = LocalPersistenceManager.shared.fetchUserProfile()?.skinType ?? SkinType.normal.rawValue
            let suggestions = RoutineEngine.shared.generateRoutine(
                from: record, skinType: skinType, productsByCondition: productsByCondition
            )
            // A clean scan has nothing to suggest, and saving the empty
            // list clears the previous scan's pending suggestions so they
            // stop appearing as "new". When conditions were found but the
            // catalogue failed, the old suggestions are kept instead.
            if !suggestions.isEmpty || conditions.isEmpty {
                LocalPersistenceManager.shared.saveSuggestions(suggestions)
            }
        }

        isLoading = false
    }

    /// Product fetch on its own, so a retry does not re-run the routine
    /// suggestion pass and duplicate the suggestions of a fresh scan.
    @MainActor
    func fetchRecommendedProducts() async {
        guard let record = self.record else { return }
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        let conditions = ConditionDetector.activeConditions(from: record)
        isGeneralCare = conditions.isEmpty

        let outcome = conditions.isEmpty
            ? await fetchGeneralCare()
            : await fetchProducts(for: conditions)

        recommendProduct = outcome.products
        // Partial success still has something to show, so only a completely
        // empty list is reported as a failure.
        if outcome.products.isEmpty, let error = outcome.error {
            errorMessage = AppStrings.loadFailureMessage(for: error)
        }
    }

    // MARK: - Fetching

    private typealias FetchOutcome = (products: [Product], error: Error?)

    /// Every active condition, in parallel.
    ///
    /// A product linked to more than one of them is kept once and carries the
    /// sum of their weights, so the worst condition's answer leads the list —
    /// which matters because the free tier only shows the first two.
    private func fetchProducts(for conditions: [(key: String, weight: Double)]) async -> FetchOutcome {
        let results = await withTaskGroup(
            of: (index: Int, key: String, weight: Double, products: [Product], error: Error?).self
        ) { group -> [(index: Int, key: String, weight: Double, products: [Product], error: Error?)] in
            for (index, condition) in conditions.enumerated() {
                group.addTask {
                    do {
                        let products = try await CatalogueService.shared
                            .fetchRecommendedProducts(for: condition.key)
                        return (index, condition.key, condition.weight, products, nil)
                    } catch {
                        AppLog.error("Condition product fetch failed", error)
                        return (index, condition.key, condition.weight, [], error)
                    }
                }
            }
            var collected: [(index: Int, key: String, weight: Double, products: [Product], error: Error?)] = []
            for await result in group { collected.append(result) }
            return collected.sorted { $0.index < $1.index }
        }
        productsByCondition = Dictionary(uniqueKeysWithValues: results.map { ($0.key, $0.products) })

        var order: [UUID] = []
        var byID: [UUID: Product] = [:]
        var weights: [UUID: Double] = [:]

        for result in results {
            for product in result.products {
                if byID[product.id] == nil {
                    order.append(product.id)
                    byID[product.id] = product
                }
                weights[product.id, default: 0] += result.weight
            }
        }

        // `order` breaks ties so the list does not reshuffle between fetches:
        // the task group finishes in whatever order the network answers.
        let sorted = order
            .enumerated()
            .sorted { lhs, rhs in
                let left = weights[lhs.element] ?? 0
                let right = weights[rhs.element] ?? 0
                return left == right ? lhs.offset < rhs.offset : left > right
            }
            .compactMap { byID[$0.element] }

        return (sorted, results.compactMap(\.error).first)
    }

    /// Clear skin still deserves a shelf: one or two staples per routine step
    /// instead of a section that draws nothing.
    private func fetchGeneralCare() async -> FetchOutcome {
        var groups: [[Product]] = []
        var firstError: Error?

        for type in ConditionDetector.generalCareProductTypes {
            do {
                let matches = try await CatalogueService.shared.fetchProductsByType(type)
                groups.append(Array(matches.prefix(2)))
            } catch {
                AppLog.error("General care product fetch failed", error)
                if firstError == nil { firstError = error }
            }
        }

        return (Self.interleave(groups), firstError)
    }

    /// Round-robin across the groups: every group's first item, then every
    /// group's second. The free tier shows only the first two products, and
    /// grouped by type those were both cleansers; interleaved they are a
    /// cleanser and a moisturizer.
    static func interleave<T>(_ groups: [[T]]) -> [T] {
        let depth = groups.map(\.count).max() ?? 0
        return (0..<depth).flatMap { index in
            groups.compactMap { index < $0.count ? $0[index] : nil }
        }
    }

    // MARK: - Advice copy

    private func adviceLines(
        for conditions: [(key: String, weight: Double)],
        record: AnalysisRecord
    ) -> [AdviceLine] {
        var lines: [AdviceLine] = []

        // Ordered by weight already, so the worst condition is advised first.
        // Low hydration can route to the redness key too; a key is advised
        // only once.
        for condition in conditions where !lines.contains(where: { $0.key == condition.key }) {
            switch condition.key {
            case "acne": lines.append(AdviceLine(key: "acne", text: String(localized: "condition_recommendation_acne")))
            case "redness": lines.append(AdviceLine(key: "redness", text: String(localized: "condition_recommendation_redness")))
            case "pigmentation": lines.append(AdviceLine(key: "pigmentation", text: String(localized: "condition_recommendation_pigmentation")))
            case "wrinkles": lines.append(AdviceLine(key: "wrinkles", text: String(localized: "condition_recommendation_wrinkles")))
            case "eyebags": lines.append(AdviceLine(key: "eyebags", text: String(localized: "condition_recommendation_eyebags")))
            default: break
            }
        }

        // Hydration is the one inverted score, and it has its own line even
        // when it already routed to the redness key above.
        if record.hydrationScore < 45.0 {
            lines.append(AdviceLine(key: "hydration", text: String(localized: "condition_recommendation_hydration")))
        }

        return lines.isEmpty
            ? [AdviceLine(key: "general", text: String(localized: "recommendation_keep_hydrated"))]
            : lines
    }
}
