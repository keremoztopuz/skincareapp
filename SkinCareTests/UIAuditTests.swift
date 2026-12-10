//
//  UIAuditTests.swift
//  SkinCareTests
//

import Testing
import Foundation
@testable import SkinCare

/// Pure rules behind the UI audit fixes: the history badge, the routine
/// time-of-day switch and the streak retention window.
struct UIAuditTests {

    // MARK: - History badge

    @Test func aCleanScanIsHealthy() {
        #expect(ConditionDetector.primaryCondition(
            acne: 10, redness: 20, pigmentation: 30, wrinkles: 25, eyebags: 5) == "healthy")
    }

    /// The old badge only named acne at 66 or more, so this scan read
    /// "Healthy" while the result screen showed moderate acne.
    @Test func moderateAcneIsNamed() {
        #expect(ConditionDetector.primaryCondition(
            acne: 50, redness: 0, pigmentation: 0, wrinkles: 0, eyebags: 0) == "acne")
    }

    @Test func theWorstConditionWins() {
        #expect(ConditionDetector.primaryCondition(
            acne: 50, redness: 40, pigmentation: 0, wrinkles: 90, eyebags: 0) == "wrinkles")
    }

    @Test func thresholdsMatchTheResultScreen() {
        // Exactly at the cut-off is not active, as in activeConditions.
        #expect(ConditionDetector.primaryCondition(
            acne: 35, redness: 35, pigmentation: 35, wrinkles: 30, eyebags: 30) == "healthy")
        #expect(ConditionDetector.primaryCondition(
            acne: 0, redness: 0, pigmentation: 0, wrinkles: 0, eyebags: 31) == "eyebags")
    }

    @Test func everyBadgeKeyIsLocalized() {
        for key in ["acne", "redness", "pigmentation", "wrinkles", "eyebags", "healthy"] {
            #expect(AppStrings.localizedCondition(key) != key)
        }
    }

    // MARK: - Routine time of day

    private func date(hour: Int) -> Date {
        var components = DateComponents()
        components.year = 2026; components.month = 12; components.day = 10
        components.hour = hour
        return Calendar(identifier: .gregorian).date(from: components)!
    }

    @Test func routineSwitchesToEveningAtSix() {
        let calendar = Calendar(identifier: .gregorian)
        #expect(RoutineViewModel.timeKey(for: date(hour: 9), calendar: calendar) == "morning")
        #expect(RoutineViewModel.timeKey(for: date(hour: 17), calendar: calendar) == "morning")
        #expect(RoutineViewModel.timeKey(for: date(hour: 18), calendar: calendar) == "evening")
        #expect(RoutineViewModel.timeKey(for: date(hour: 23), calendar: calendar) == "evening")
    }

    // MARK: - Streak

    @Test func streakHistoryOutlastsAWeek() {
        #expect(RoutineCompletionStore.shared.keepDays > 7)
    }
}
