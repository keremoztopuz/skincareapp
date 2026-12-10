//
//  ProFeature.swift
//  SkinCare
//

import Foundation

/// What Pro unlocks, listed once so the paywall and the profile card cannot
/// drift apart again. Each row matches a gate the code really enforces:
/// the scan quota, the three Pro condition readings, history past the last
/// five scans, more than two result products, and the routine screen.
enum ProFeature: CaseIterable {
    case unlimitedScans
    case fullAnalysis
    case fullHistory
    case allRecommendations
    case routine

    var icon: String {
        switch self {
        case .unlimitedScans: return "infinity"
        case .fullAnalysis: return "waveform.path.ecg"
        case .fullHistory: return "clock.arrow.circlepath"
        case .allRecommendations: return "bag.fill"
        case .routine: return "sparkles"
        }
    }

    var title: String {
        switch self {
        case .unlimitedScans: return NSLocalizedString("upgrade_feature_unlimited_scans", comment: "")
        case .fullAnalysis: return NSLocalizedString("upgrade_feature_full_analysis", comment: "")
        case .fullHistory: return NSLocalizedString("upgrade_feature_full_history", comment: "")
        case .allRecommendations: return NSLocalizedString("upgrade_feature_unlimited_recommendations", comment: "")
        case .routine: return NSLocalizedString("upgrade_feature_routine", comment: "")
        }
    }
}
