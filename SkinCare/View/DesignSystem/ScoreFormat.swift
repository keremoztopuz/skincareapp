//
//  ScoreFormat.swift
//  SkinCare
//

import Foundation

/// Locale-aware text for scores, so Turkish shows "%63" rather than the
/// English "63%" that was hard-coded in each view.
enum ScoreFormat {
    /// A 0-100 value as a whole percentage in the user's locale.
    static func percent(_ value: Double, locale: Locale = .current) -> String {
        (value.rounded() / 100).formatted(
            .percent.precision(.fractionLength(0)).locale(locale)
        )
    }

    static func percent(_ value: Int, locale: Locale = .current) -> String {
        percent(Double(value), locale: locale)
    }

    /// A signed change, "+12" or "−5", for scores that are points on a
    /// 0-100 scale rather than percentages.
    static func signedPoints(_ value: Double) -> String {
        let whole = Int(value.rounded())
        return whole > 0 ? "+\(whole)" : whole < 0 ? "−\(abs(whole))" : "0"
    }

    /// A signed percentage change in the user's locale.
    static func signedPercent(_ value: Double, locale: Locale = .current) -> String {
        let whole = value.rounded()
        let magnitude = percent(abs(whole), locale: locale)
        return whole > 0 ? "+" + magnitude : whole < 0 ? "−" + magnitude : percent(0, locale: locale)
    }
}
