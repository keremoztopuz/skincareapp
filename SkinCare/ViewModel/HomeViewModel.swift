//
//  HomeViewModel.swift
//  SkinCare
//
//  Created by Kerem Öztopuz on 20.04.2026.
//

import Foundation
import SwiftUI
internal import CoreData
internal import Combine

struct ScoreTrendPoint: Identifiable {
    let id: NSManagedObjectID
    let date: Date
    let score: Double
}

struct RoutineStepDisplay: Identifiable {
    let id: UUID
    let typeName: String
    let productName: String?
    let isCompleted: Bool
}

class HomeViewModel: ObservableObject {
    @Published var userName: String = ""
    @Published var articles: [Articles] = []
    @Published var products: [Product] = []
    /// True when `products` was picked for the latest scan's conditions,
    /// false when it is the plain catalogue (no scan yet, or no match).
    @Published var productsArePersonalized = false
    private var catalogue: [Product] = []
    private var personalizedForRecord: NSManagedObjectID?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    // Latest scan. An average over all history hid progress: a user whose
    // newest scan scored 56 still saw 39 on Home.
    @Published var latestOverallScore: Int = 0
    @Published var latestHydration: Int = 0
    @Published var latestOiliness: Int = 0
    @Published var latestInflammation: Int = 0
    /// Overall score change against the scan before the latest one; nil
    /// when there is only one dated scan.
    @Published var overallChange: Int?
    @Published var hasStatistics = false

    // Overall score trend, oldest first, capped to the last 10 scans.
    @Published var scoreTrend: [ScoreTrendPoint] = []

    // Routine Summary
    @Published var routineSteps: [RoutineStepDisplay] = []
    @Published var pendingSuggestionCount: Int = 0

    var completedStepCount: Int { routineSteps.filter(\.isCompleted).count }

    /// Single source for the morning/evening switch, shared with the view.
    var routineTimeKey: String {
        RoutineViewModel.timeKey()
    }

    init(loadCloudData: Bool = true) {
        // Local data is loaded from the view's onAppear, which also fires on
        // first appearance — fetching here too just doubled the work.
        if loadCloudData {
            Task { await fetchAllCloudData() }
        }
    }
    
    @MainActor
    func fetchAllCloudData() async {
        // Only concurrency is guarded. An "already loaded" guard used to sit
        // here too, which made the retry button a no-op and left the first
        // snapshot on screen for the rest of the process lifetime.
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        do {
            async let fetchedProducts = CatalogueService.shared.fetchProducts()
            async let fetchedArticles = CatalogueService.shared.fetchArticles()

            let (p, a) = try await (fetchedProducts, fetchedArticles)

            self.catalogue = p
            self.articles = a
            self.personalizedForRecord = nil
            await refreshRecommendations()
        } catch {
            self.errorMessage = AppStrings.loadFailureMessage(for: error)
            AppLog.error("Home cloud fetch failed", error)
        }

        isLoading = false
    }
    
    /// Picks the home products for the latest scan's worst conditions, using
    /// the same condition keys and catalogue endpoint as the result screen.
    /// Falls back to the catalogue when there is no scan or nothing matches.
    /// Re-runs only when the latest scan changes, so calling it from
    /// `onAppear` costs nothing on ordinary tab switches.
    @MainActor
    func refreshRecommendations(using manager: LocalPersistenceManager? = nil) async {
        let latest = (manager ?? .shared).fetchAnalysisRecords()
            .max { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
        guard let latest else {
            products = catalogue
            productsArePersonalized = false
            personalizedForRecord = nil
            return
        }
        guard latest.objectID != personalizedForRecord || products.isEmpty else { return }
        personalizedForRecord = latest.objectID

        let keys = ConditionDetector.activeConditions(from: latest).prefix(2).map(\.key)
        var picked: [Product] = []
        var seen = Set<UUID>()
        var failed = false
        for key in keys {
            do {
                let matches = try await CatalogueService.shared.fetchRecommendedProducts(for: key)
                for product in matches where seen.insert(product.id).inserted {
                    picked.append(product)
                }
            } catch {
                AppLog.error("Home recommendation fetch failed", error)
                failed = true
            }
        }

        // A failed fetch must not count as done for this scan: otherwise
        // the catalogue fallback stays on screen until the next scan, even
        // after the network is back. "No match" is a real answer and stays.
        if failed {
            personalizedForRecord = nil
        }

        if picked.isEmpty {
            products = catalogue
            productsArePersonalized = false
        } else {
            products = picked
            productsArePersonalized = true
        }
    }

    @MainActor
    func fetchStatistics(using manager: LocalPersistenceManager? = nil) {
        let records = (manager ?? .shared).fetchAnalysisRecords()
        hasStatistics = !records.isEmpty
        guard hasStatistics else {
            latestOverallScore = 0
            latestHydration = 0
            latestOiliness = 0
            latestInflammation = 0
            overallChange = nil
            scoreTrend = []
            return
        }

        // Newest first by date; an undated record sorts last, so it is only
        // "latest" when nothing else exists.
        let byDate = records.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
        let latest = byDate[0]
        let previous = byDate.dropFirst().first { $0.date != nil }

        let trend = records
            .compactMap { record -> ScoreTrendPoint? in
                guard let date = record.date else { return nil }
                return ScoreTrendPoint(id: record.objectID, date: date, score: record.overallScore)
            }
            .sorted { $0.date < $1.date }
            .suffix(10)

        latestOverallScore = ScoreFormat.whole(latest.overallScore)
        latestHydration = ScoreFormat.whole(latest.hydrationScore)
        latestOiliness = ScoreFormat.whole(latest.oilinessScore)
        latestInflammation = ScoreFormat.whole(latest.inflammationScore)
        overallChange = previous.map {
            ScoreFormat.wholeChange(from: $0.overallScore, to: latest.overallScore)
        }
        scoreTrend = Array(trend)
    }
    
    func fetchRoutineSummary() {
        let timeKey = routineTimeKey
        let items = LocalPersistenceManager.shared.fetchRoutineItems(for: timeKey)
        let completed = RoutineCompletionStore.shared.completedIDs(time: timeKey)
        routineSteps = items.sorted(by: { $0.stepOrder < $1.stepOrder }).compactMap { item in
            guard let id = item.id, let type = item.productType else { return nil }
            return RoutineStepDisplay(
                id: id,
                typeName: AppStrings.localizedProductType(type),
                productName: item.productName,
                isCompleted: completed.contains(id)
            )
        }
        pendingSuggestionCount = LocalPersistenceManager.shared.fetchPendingSuggestions().count
    }

    func fetchNames() {
        let profile = LocalPersistenceManager.shared.fetchUserProfile()
        self.userName = profile?.name ?? ""
    }
}
