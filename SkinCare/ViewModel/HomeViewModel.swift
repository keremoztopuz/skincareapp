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

    // Average Statistics
    @Published var avgOverallScore: Int = 0
    @Published var avgHydration: Int = 0
    @Published var avgOiliness: Int = 0
    @Published var avgInflammation: Int = 0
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
        for key in keys {
            let matches = (try? await CatalogueService.shared.fetchRecommendedProducts(for: key)) ?? []
            for product in matches where seen.insert(product.id).inserted {
                picked.append(product)
            }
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
            avgOverallScore = 0
            avgHydration = 0
            avgOiliness = 0
            avgInflammation = 0
            scoreTrend = []
            return
        }
        
        let count = Double(records.count)
        let totalOverall = records.reduce(0.0) { $0 + $1.overallScore }
        let totalHydration = records.reduce(0.0) { $0 + $1.hydrationScore }
        let totalOiliness = records.reduce(0.0) { $0 + $1.oilinessScore }
        let totalInflammation = records.reduce(0.0) { $0 + $1.inflammationScore }
        
        let trend = records
            .compactMap { record -> ScoreTrendPoint? in
                guard let date = record.date else { return nil }
                return ScoreTrendPoint(id: record.objectID, date: date, score: record.overallScore)
            }
            .sorted { $0.date < $1.date }
            .suffix(10)

        avgOverallScore = ScoreFormat.whole(totalOverall / count)
        avgHydration = ScoreFormat.whole(totalHydration / count)
        avgOiliness = ScoreFormat.whole(totalOiliness / count)
        avgInflammation = ScoreFormat.whole(totalInflammation / count)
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
