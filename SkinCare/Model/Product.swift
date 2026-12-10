//
//  Product.swift
//  SkinCare
//
//  Created by Kerem Öztopuz on 29.04.2026.
//

import Foundation

struct Product: Identifiable, Codable {
    let id: UUID
    let name: String
    let brand: String?
    let description: String?
    let descriptionTr: String?
    let imageUrl: String?
    let productType: String?
    let activeIngredients: String?
    let usageTime: String?
    let frequency: String?
    let contraindications: String?
    let skinTypes: [String]?
    let isActive: Bool?
    
    enum CodingKeys: String, CodingKey {
        case id, name, brand, description
        case descriptionTr = "description_tr"
        case imageUrl = "image_url"
        case productType = "product_type"
        case activeIngredients = "active_ingredients"
        case usageTime = "usage_time"
        case frequency, contraindications
        case skinTypes = "skin_types"
        case isActive = "is_active"
    }

    /// Catalogue copy lives in the database, so Localizable.strings cannot
    /// reach it. Follow the language the app is actually rendered in rather
    /// than the device locale, so the description matches the surrounding UI.
    var localizedDescription: String? {
        guard Bundle.main.preferredLocalizations.first?.hasPrefix("tr") == true,
              let tr = descriptionTr, !tr.isEmpty else { return description }
        return tr
    }

    /// `usage_time` holds one of a few fixed catalogue values; unknown ones
    /// are shown as stored rather than hidden.
    var localizedUsageTime: String? {
        guard let usageTime, !usageTime.isEmpty else { return nil }
        let keys = ["morning": "usage_time_morning", "night": "usage_time_night",
                    "morning & night": "usage_time_morning_night"]
        return keys[usageTime.lowercased()].map { NSLocalizedString($0, comment: "") } ?? usageTime
    }

    var localizedFrequency: String? {
        guard let frequency, !frequency.isEmpty else { return nil }
        let keys = ["daily": "frequency_daily", "once a week": "frequency_once_week",
                    "1-2 times a week": "frequency_1_2_week", "3-4 times a week": "frequency_3_4_week",
                    "as needed": "frequency_as_needed"]
        return keys[frequency.lowercased()].map { NSLocalizedString($0, comment: "") } ?? frequency
    }

    var localizedSkinTypes: String? {
        guard let skinTypes, !skinTypes.isEmpty else { return nil }
        return skinTypes
            .map { SkinType(rawValue: $0)?.localizedTitle ?? $0 }
            .formatted(.list(type: .and))
    }
}
