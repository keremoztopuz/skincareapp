import Foundation
import SwiftUI
internal import CoreData
internal import Combine

class RoutineViewModel: ObservableObject {
    // MARK: - Properties
    @Published var saveFailed = false
    @Published var morningItems: [RoutineItem] = []
    @Published var eveningItems: [RoutineItem] = []
    @Published var pendingSuggestions: [RoutineSuggestion] = []
    @Published var isLoading: Bool = false
    @Published var showAddProduct: Bool = false
    /// Opens on the routine Home is showing, so tapping the evening card in
    /// the evening lands on the evening tab.
    @Published var selectedRoutineTime: String = RoutineViewModel.timeKey() {
        didSet { refreshCompletions() }
    }
    @Published var addingStepOrder: Int16 = 0
    @Published var addingProductTypes: [String] = []
    @Published var completedIDs: Set<UUID> = []

    private let manager = LocalPersistenceManager.shared
    private let completionStore = RoutineCompletionStore.shared

    /// The routine for the time of day: morning before 18:00, evening after.
    /// Home's routine card and this screen both read it, so they agree.
    static func timeKey(for date: Date = Date(), calendar: Calendar = .current) -> String {
        calendar.component(.hour, from: date) < 18 ? "morning" : "evening"
    }

    // MARK: - Initialization
    init() {
        loadRoutine()
    }

    // MARK: - Methods
    func loadRoutine() {
        morningItems = manager.fetchRoutineItems(for: "morning")
        eveningItems = manager.fetchRoutineItems(for: "evening")
        pendingSuggestions = manager.fetchPendingSuggestions()
        refreshCompletions()
    }

    func refreshCompletions() {
        completedIDs = completionStore.completedIDs(time: selectedRoutineTime)
    }

    func isCompleted(_ item: RoutineItem) -> Bool {
        guard let id = item.id else { return false }
        return completedIDs.contains(id)
    }

    func toggleCompleted(_ item: RoutineItem) {
        guard let id = item.id else { return }
        completionStore.toggle(id, time: selectedRoutineTime)
        refreshCompletions()
    }

    func acceptSuggestion(_ suggestion: RoutineSuggestion) {
        saveFailed = !manager.acceptSuggestions([suggestion])
        loadRoutine()
    }

    func dismissSuggestion(_ suggestion: RoutineSuggestion) {
        saveFailed = !manager.dismissSuggestion(suggestion)
        pendingSuggestions = manager.fetchPendingSuggestions()
    }

    func acceptAllSuggestions() {
        saveFailed = !manager.acceptSuggestions(pendingSuggestions)
        loadRoutine()
    }

    func dismissAllSuggestions() {
        saveFailed = !manager.dismissAllSuggestions()
        loadRoutine()
    }

    func removeItem(_ item: RoutineItem) {
        saveFailed = !manager.deleteRoutineItem(item)
        loadRoutine()
    }

    func addProductManually(product: Product, routineTime: String, stepOrder: Int16) {
        saveFailed = !manager.saveRoutineItem(
            productId: product.id,
            productName: product.name,
            productBrand: product.brand,
            productImageUrl: product.imageUrl,
            productType: product.productType ?? "",
            routineTime: routineTime,
            stepOrder: stepOrder,
            isManuallyAdded: true
        )
        loadRoutine()
    }

    var currentItems: [RoutineItem] {
        selectedRoutineTime == "morning" ? morningItems : eveningItems
    }

    struct RoutineStep {
        let order: Int16
        let label: String
        let icon: String
        let productTypes: [String]
    }

    /// 1-based position of `step` in the visible list. Step orders are
    /// slot ids with gaps (morning skips 2), so they cannot be shown as-is.
    func displayNumber(for step: RoutineStep) -> Int {
        (currentSteps.firstIndex(where: { $0.order == step.order }) ?? 0) + 1
    }

    var currentSteps: [RoutineStep] {
        if selectedRoutineTime == "morning" {
            return [
                RoutineStep(order: 0, label: AppStrings.localizedProductType("cleanser"), icon: "drop.fill", productTypes: ["cleanser"]),
                RoutineStep(order: 1, label: AppStrings.localizedProductType("serum"), icon: "flask.fill", productTypes: ["serum"]),
                RoutineStep(order: 3, label: AppStrings.localizedProductType("moisturizer"), icon: "humidity.fill", productTypes: ["moisturizer"]),
                RoutineStep(order: 4, label: AppStrings.localizedProductType("sunscreen"), icon: "sun.max.fill", productTypes: ["sunscreen"])
            ]
        } else {
            return [
                RoutineStep(order: 0, label: AppStrings.localizedProductType("cleanser"), icon: "drop.fill", productTypes: ["cleanser"]),
                RoutineStep(order: 1, label: AppStrings.localizedProductType("treatment"), icon: "cross.vial.fill", productTypes: ["treatment"]),
                RoutineStep(order: 2, label: AppStrings.localizedProductType("eye_cream"), icon: "eye.fill", productTypes: ["eye_cream", "eye_serum"]),
                RoutineStep(order: 3, label: AppStrings.localizedProductType("moisturizer"), icon: "humidity.fill", productTypes: ["moisturizer"])
            ]
        }
    }
}
