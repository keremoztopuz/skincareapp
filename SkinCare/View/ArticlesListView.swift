import SwiftUI

/// Every article in one place, with a type filter and a text search. The
/// Home carousel only shows what fits sideways; past the first few cards an
/// article could only be reached by swiping through all of them.
struct ArticlesListView: View {
    // MARK: - Properties
    @Environment(\.dismiss) private var dismiss
    let articles: [Articles]
    @State private var query = ""
    /// The localized type name, or nil for "All".
    @State private var selectedType: String?

    private var types: [String] {
        var seen = Set<String>()
        return articles.map(\.localizedType).filter { seen.insert($0).inserted }
    }

    private var visibleArticles: [Articles] {
        Self.filter(articles, type: selectedType, query: query)
    }

    /// Pure so it can be tested without a view: type first, then the query
    /// against title and body in the language the app is showing.
    static func filter(_ articles: [Articles], type: String?, query: String) -> [Articles] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        return articles.filter { article in
            guard type == nil || article.localizedType == type else { return false }
            guard !trimmed.isEmpty else { return true }
            return article.localizedTitle.localizedStandardContains(trimmed)
                || (article.localizedContent?.localizedStandardContains(trimmed) ?? false)
        }
    }

    // MARK: - Body
    var body: some View {
        ZStack {
            Color.brandBackground.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    BackHeaderBar(title: NSLocalizedString("all_articles", comment: "")) { dismiss() }

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.brandPrimary)
                            .font(.scaled(size: 16, weight: .bold))
                        TextField(NSLocalizedString("search_articles", comment: ""), text: $query)
                            .font(.scaled(size: 16))
                    }
                    .padding(.vertical, 14)
                    .padding(.horizontal, 18)
                    .background(Color.white)
                    .cornerRadius(Radius.card)
                    .cardShadow()
                    .padding(.horizontal, 20)

                    if types.count > 1 {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                typeChip(title: NSLocalizedString("all_types", comment: ""), type: nil)
                                ForEach(types, id: \.self) { type in
                                    typeChip(title: type, type: type)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }

                    if visibleArticles.isEmpty {
                        Text(NSLocalizedString("no_articles_found", comment: ""))
                            .font(.scaled(size: 14))
                            .foregroundColor(.gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(visibleArticles) { article in
                                NavigationLink(destination: DetailView(type: .news(article))) {
                                    articleRow(article)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
        .interactiveSwipeBack()
        .statusBarBackground()
    }

    // MARK: - Pieces
    private func typeChip(title: String, type: String?) -> some View {
        let isSelected = selectedType == type
        return Button { selectedType = type } label: {
            Text(title)
                .font(.scaled(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .white : .brandPrimary)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(isSelected ? Color.brandPrimary : Color.brandBlush)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func articleRow(_ article: Articles) -> some View {
        HStack(alignment: .top, spacing: 14) {
            RemoteImage(article.imageUrl, symbol: "newspaper.fill")
                .frame(width: 84, height: 84)

            VStack(alignment: .leading, spacing: 6) {
                Text(article.localizedType)
                    .font(.scaled(size: 11, weight: .bold))
                    .foregroundColor(.brandPrimary)
                Text(article.localizedTitle)
                    .font(.scaled(size: 15, weight: .bold))
                    .foregroundColor(.brandText)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.scaled(size: 13, weight: .bold))
                .foregroundColor(.gray.opacity(0.3))
                .padding(.top, 4)
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
        .cardShadow()
    }
}
