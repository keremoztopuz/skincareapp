//
//  ArticleBody.swift
//  SkinCare
//

import Foundation

/// One reference at the end of an article.
struct ArticleSource: Hashable {
    let label: String
    let url: URL?
}

/// An article's text split into the readable body and its source list.
///
/// The catalogue stores sources inside the content as a trailing block:
///
///     Sources:
///     - American Academy of Dermatology, How to safely exfoliate: https://…
///
/// ("Kaynaklar:" in Turkish). Shown as plain text, the raw URLs were long and
/// unreadable; split out, each source can be drawn as a tappable title.
struct ArticleBody {
    let text: String
    let sources: [ArticleSource]

    private static let headers = ["Sources:", "Kaynaklar:"]

    init(_ content: String) {
        let lines = content.components(separatedBy: "\n")
        guard let headerIndex = lines.lastIndex(where: {
            Self.headers.contains($0.trimmingCharacters(in: .whitespaces))
        }) else {
            text = content.trimmingCharacters(in: .whitespacesAndNewlines)
            sources = []
            return
        }

        text = lines[..<headerIndex]
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        sources = lines[(headerIndex + 1)...].compactMap(Self.parseSource)
    }

    /// "- Label: https://…" → label and URL. A line without a link keeps its
    /// text so a source is never silently dropped.
    private static func parseSource(_ line: String) -> ArticleSource? {
        var entry = line.trimmingCharacters(in: .whitespaces)
        if entry.hasPrefix("- ") { entry.removeFirst(2) }
        guard !entry.isEmpty else { return nil }

        guard let range = entry.range(of: ": http", options: .backwards) else {
            return ArticleSource(label: entry, url: nil)
        }
        let label = String(entry[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
        let link = String(entry[entry.index(range.lowerBound, offsetBy: 2)...])
            .trimmingCharacters(in: .whitespaces)
        return ArticleSource(label: label.isEmpty ? link : label, url: URL(string: link))
    }
}
