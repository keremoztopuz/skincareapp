//
//  UIAuditTests.swift
//  SkinCareTests
//

import Testing
import Foundation
import UIKit
internal import CoreData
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

/// English counts read "1 day", not "1 days"; Turkish keeps its single form.
struct PluralTests {
    private func format(_ key: String, _ count: Int, language: String) -> String {
        let path = Bundle(for: BundleToken.self).path(forResource: language, ofType: "lproj")
            ?? Bundle.main.path(forResource: language, ofType: "lproj")!
        let bundle = Bundle(path: path)!
        let format = bundle.localizedString(forKey: key, value: nil, table: nil)
        return String(format: format, locale: Locale(identifier: language), count)
    }

    @Test func englishUsesSingularForOne() {
        #expect(format("routine_streak_days_%lld", 1, language: "en") == "1 day")
        #expect(format("routine_streak_days_%lld", 30, language: "en") == "30 days")
        #expect(format("scans_left", 1, language: "en") == "1 scan left.")
        #expect(format("new_suggestions_%lld", 1, language: "en") == "1 new suggestion")
        #expect(format("products_count_%lld", 2, language: "en") == "2 products")
    }

    @Test func turkishKeepsOneForm() {
        #expect(format("routine_streak_days_%lld", 1, language: "tr") == "1 gün")
        #expect(format("scans_left", 3, language: "tr") == "3 tarama kaldı.")
    }
}

private final class BundleToken {}

/// Scores read the same on every screen and in the user's language.
struct ScoreFormatTests {
    @Test func turkishPercentSignLeads() {
        #expect(ScoreFormat.percent(63, locale: Locale(identifier: "tr_TR")) == "%63")
        #expect(ScoreFormat.percent(63, locale: Locale(identifier: "en_US")) == "63%")
    }

    @Test func scoresRoundTheWayTheRingDoes() {
        #expect(ScoreFormat.whole(20.6) == 21)
        #expect(ScoreFormat.whole(56.4) == 56)
    }

    /// The change matches the two numbers on screen, not the raw difference.
    @Test func changeMatchesTheShownScores() {
        #expect(ScoreFormat.wholeChange(from: 20.4, to: 56.5) == 37)
        #expect(ScoreFormat.signedPoints(-53) == "−53")
        #expect(ScoreFormat.signedPoints(0) == "0")
    }
}

/// Article sources are split out of the body so they can be shown as links.
struct ArticleBodyTests {
    @Test func splitsEnglishSources() {
        let body = ArticleBody("""
        First paragraph.

        Second paragraph.

        Sources:
        - Al-Niaimi F, Chiang NYZ (2017), Topical Vitamin C and the Skin. J Clin Aesthet Dermatol: https://pmc.ncbi.nlm.nih.gov/articles/PMC5605218/
        - Stanford Medicine, A sunscreen 'gamechanger'?: https://med.stanford.edu/news
        """)
        #expect(body.text == "First paragraph.\n\nSecond paragraph.")
        #expect(body.sources.count == 2)
        #expect(body.sources[0].label == "Al-Niaimi F, Chiang NYZ (2017), Topical Vitamin C and the Skin. J Clin Aesthet Dermatol")
        #expect(body.sources[0].url?.absoluteString == "https://pmc.ncbi.nlm.nih.gov/articles/PMC5605218/")
        #expect(body.sources[1].label == "Stanford Medicine, A sunscreen 'gamechanger'?")
    }

    @Test func splitsTurkishSources() {
        let body = ArticleBody("Metin.\n\nKaynaklar:\n- Amerikan Dermatoloji Akademisi (AAD), Başlık: https://www.aad.org/x")
        #expect(body.text == "Metin.")
        #expect(body.sources.first?.label == "Amerikan Dermatoloji Akademisi (AAD), Başlık")
    }

    @Test func articleWithoutSourcesIsUnchanged() {
        let body = ArticleBody("Just text.\n")
        #expect(body.text == "Just text.")
        #expect(body.sources.isEmpty)
    }
}

/// The general care shelf: the free tier's first two products must cover
/// two different routine steps, not two cleansers.
struct GeneralCareOrderTests {
    @Test func interleavesOneItemPerGroupFirst() {
        let groups = [["c1", "c2"], ["m1", "m2"], ["s1", "s2"]]
        #expect(ResultsViewModel.interleave(groups) == ["c1", "m1", "s1", "c2", "m2", "s2"])
    }

    @Test func freeTierCutOffSpansTwoSteps() {
        let groups = [["c1", "c2"], ["m1", "m2"], ["s1"]]
        #expect(Array(ResultsViewModel.interleave(groups).prefix(2)) == ["c1", "m1"])
    }

    @Test func toleratesShortAndEmptyGroups() {
        #expect(ResultsViewModel.interleave([["c1"], [], ["s1", "s2"]]) == ["c1", "s1", "s2"])
        #expect(ResultsViewModel.interleave([[String]]()).isEmpty)
    }
}

/// The on-device photo check that runs before any upload.
struct PhotoQualityTests {
    @Test func aWellFramedPhotoPasses() {
        #expect(PhotoQuality.issue(faceWidth: 0.45, yaw: 0.1, roll: -0.05, brightness: 0.5) == nil)
        // Older Vision revisions report no angles or brightness: not a reason to refuse.
        #expect(PhotoQuality.issue(faceWidth: 0.45, yaw: nil, roll: nil, brightness: nil) == nil)
    }

    @Test func eachProblemHasItsOwnMessage() {
        #expect(PhotoQuality.issue(faceWidth: 0.1, yaw: 0, roll: 0, brightness: 0.5) == "analysis_error_too_far")
        #expect(PhotoQuality.issue(faceWidth: 0.45, yaw: 0.8, roll: 0, brightness: 0.5) == "analysis_error_angle")
        #expect(PhotoQuality.issue(faceWidth: 0.45, yaw: 0, roll: -0.7, brightness: 0.5) == "analysis_error_angle")
        #expect(PhotoQuality.issue(faceWidth: 0.45, yaw: 0, roll: 0, brightness: 0.05) == "analysis_error_too_dark")
        #expect(PhotoQuality.issue(faceWidth: 0.45, yaw: 0, roll: 0, brightness: 0.97) == "analysis_error_too_bright")
    }

    @Test func brightnessReadsTheImage() throws {
        func solid(_ color: UIColor) -> CGImage {
            UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { context in
                color.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
            }.cgImage!
        }
        let black = try #require(PhotoQuality.brightness(of: solid(.black)))
        let white = try #require(PhotoQuality.brightness(of: solid(.white)))
        #expect(black < PhotoQuality.minBrightness)
        #expect(white > PhotoQuality.maxBrightness)
    }
}

/// Small findings: search fields, the articles list, routine slots, reminders.
@MainActor
struct SmallFindingsTests {
    private func product(_ json: String) throws -> Product {
        try JSONDecoder().decode(Product.self, from: Data(json.utf8))
    }

    @Test func searchFindsIngredientTypeAndSkinType() throws {
        let gel = try product("""
        {"id":"7F1E5E0C-1111-4C1A-9E7B-000000000001","name":"Cleanance Gel","brand":"Avène",
         "product_type":"cleanser","active_ingredients":"Niacinamide, Zinc","skin_types":["oily"]}
        """)
        #expect(SearchViewModel.matches(gel, query: "niacin"))
        #expect(SearchViewModel.matches(gel, query: "avene"))          // diacritics ignored
        #expect(SearchViewModel.matches(gel, query: "cleanser"))
        #expect(SearchViewModel.matches(gel, query: AppStrings.localizedProductType("cleanser")))
        #expect(SearchViewModel.matches(gel, query: AppStrings.localizedSkinType("oily")))
        #expect(!SearchViewModel.matches(gel, query: "retinol"))
    }

    @Test func articlesFilterByTypeAndText() throws {
        let decoder = JSONDecoder()
        let articles = try decoder.decode([Articles].self, from: Data("""
        [{"id":"7F1E5E0C-2222-4C1A-9E7B-000000000001","title":"Sunscreen basics","content":"SPF explained","article_type":"Tips"},
         {"id":"7F1E5E0C-2222-4C1A-9E7B-000000000002","title":"New retinol launch","content":"A product","article_type":"Product News"}]
        """.utf8))
        let tips = articles[0].localizedType
        #expect(ArticlesListView.filter(articles, type: nil, query: "").count == 2)
        #expect(ArticlesListView.filter(articles, type: tips, query: "").map(\.title) == ["Sunscreen basics"])
        #expect(ArticlesListView.filter(articles, type: nil, query: "spf").map(\.title) == ["Sunscreen basics"])
        #expect(ArticlesListView.filter(articles, type: tips, query: "retinol").isEmpty)
    }

    @Test func swappingASlotsProductKeepsItsTick() throws {
        let manager = LocalPersistenceManager(context: PersistenceController(inMemory: true).container.viewContext)
        manager.saveRoutineItem(productId: UUID(), productName: "A", productBrand: nil, productImageUrl: nil,
                                productType: "cleanser", routineTime: "morning", stepOrder: 0, isManuallyAdded: true)
        let firstID = try #require(manager.fetchRoutineItems(for: "morning").first?.id)
        manager.saveRoutineItem(productId: UUID(), productName: "B", productBrand: nil, productImageUrl: nil,
                                productType: "cleanser", routineTime: "morning", stepOrder: 0, isManuallyAdded: true)
        let items = manager.fetchRoutineItems(for: "morning")
        #expect(items.count == 1)
        #expect(items.first?.productName == "B")
        #expect(items.first?.id == firstID)
    }

    @Test func reminderTimesDefaultAndPersist() throws {
        let defaults = try #require(UserDefaults(suiteName: "RoutineRemindersTests"))
        defaults.removePersistentDomain(forName: "RoutineRemindersTests")
        let reminders = RoutineReminders(defaults: defaults)
        #expect(reminders.time(for: .morning) == DateComponents(hour: 8, minute: 30))
        #expect(reminders.time(for: .evening) == DateComponents(hour: 21, minute: 30))
        reminders.setTime(DateComponents(hour: 7, minute: 5), for: .morning)
        #expect(reminders.time(for: .morning) == DateComponents(hour: 7, minute: 5))
        #expect(!reminders.isEnabled)
    }
}
