//
//  DetailView.swift
//  SkinCare
//
//  Created by SkinCare on 13.05.2026.
//

import SwiftUI

enum DetailType {
    case product(Product)
    case news(Articles)
}

struct DetailView: View {
    @Environment(\.dismiss) var dismiss
    let type: DetailType
    @State private var fullProduct: Product?
    @State private var fullArticle: Articles?
    @State private var isLoadingFullDetail = false
    /// The summary row is shown as a fallback, so a failed detail fetch is
    /// a partial page rather than a blank one — but it still has to say so.
    @State private var loadErrorMessage: String?
    
    var body: some View {
        ZStack {
            Color.brandBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // MARK: - Header
                BackHeaderBar(title: navigationTitle) { dismiss() }
                    .padding(.bottom, 20)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        if isLoadingFullDetail {
                            // The page in outline: hero image, title, body.
                            VStack(alignment: .leading, spacing: 20) {
                                SkeletonBox()
                                    .frame(height: 260)
                                SkeletonText(lines: 2, lineHeight: 20)
                                SkeletonText(lines: 6)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            if let loadErrorMessage {
                                HStack(spacing: 10) {
                                    Text(loadErrorMessage)
                                        .font(.scaled(size: 13))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Button(AppStrings.tryAgain) {
                                        loadFullDetail()
                                    }
                                    .font(.scaled(size: 13, weight: .bold))
                                    .foregroundColor(.brandPrimary)
                                }
                                .padding(12)
                                .background(Color.brandBlush)
                                .cornerRadius(Radius.card)
                            }

                            switch type {
                            case .product(let product):
                                ProductDetailContent(product: fullProduct ?? product)
                            case .news(let article):
                                ArticleDetailContent(article: fullArticle ?? article)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .interactiveSwipeBack()
        .statusBarBackground()
        .onAppear {
            // onAppear also fires when a pushed screen or sheet on top is
            // dismissed; refetching then only flashed the loading state.
            guard fullProduct == nil && fullArticle == nil else { return }
            loadFullDetail()
        }
    }
    
    private func loadFullDetail() {
        isLoadingFullDetail = true
        loadErrorMessage = nil
        // @MainActor: the task writes view @State, and a task created in a
        // nonisolated method would otherwise run off the main actor.
        Task { @MainActor in
            do {
                switch type {
                case .product(let product):
                    self.fullProduct = try await CatalogueService.shared.fetchProductDetail(id: product.id)
                case .news(let article):
                    self.fullArticle = try await CatalogueService.shared.fetchArticleDetail(id: article.id)
                }
            } catch {
                loadErrorMessage = AppStrings.loadFailureMessage(for: error)
                AppLog.error("Product detail fetch failed", error)
            }
            isLoadingFullDetail = false
        }
    }
    
    private var navigationTitle: String {
        switch type {
        case .product: return AppStrings.productDetails
        case .news: return AppStrings.article
        }
    }
}

// MARK: - Product Detail Component
struct ProductDetailContent: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Image
            RemoteImage(product.imageUrl)
                .frame(maxWidth: .infinity)
                .frame(height: 350)
                .cardShadow()

            VStack(alignment: .leading, spacing: 8) {
                Text(product.brand ?? AppStrings.unknownBrand)
                    .font(.scaled(size: 14, weight: .medium))
                    .foregroundColor(.gray)

                Text(product.name)
                    .font(.scaled(size: 28, weight: .bold))
                    .foregroundColor(.brandText)
            }

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                Text(NSLocalizedString("description", comment: ""))
                    .font(.scaled(size: 18, weight: .bold))
                    .foregroundColor(.brandText)

                Text(product.localizedDescription ?? AppStrings.noProductDescription)
                    .font(.scaled(size: 16))
                    .foregroundColor(.gray)
                    .lineSpacing(4)
            }

            if let ingredients = product.activeIngredients {
                VStack(alignment: .leading, spacing: 12) {
                    Text(NSLocalizedString("active_ingredients", comment: ""))
                        .font(.scaled(size: 18, weight: .bold))
                        .foregroundColor(.brandText)

                    Text(ingredients)
                        .font(.scaled(size: 16))
                        .foregroundColor(.gray)
                }
            }

            // Decoded from the catalogue all along but never shown; the
            // cautions matter given the patch-test advice in the disclaimer.
            let usageRows: [(String, String)] = [
                (NSLocalizedString("product_when", comment: ""), product.localizedUsageTime),
                (NSLocalizedString("product_how_often", comment: ""), product.localizedFrequency),
                (NSLocalizedString("product_skin_types", comment: ""), product.localizedSkinTypes)
            ].compactMap { label, value in value.map { (label, $0) } }

            if !usageRows.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(NSLocalizedString("product_how_to_use", comment: ""))
                        .font(.scaled(size: 18, weight: .bold))
                        .foregroundColor(.brandText)
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(usageRows, id: \.0) { label, value in
                            HStack(alignment: .firstTextBaseline) {
                                Text(label)
                                    .font(.scaled(size: 14, weight: .medium))
                                    .foregroundColor(.gray)
                                Spacer(minLength: 12)
                                Text(value)
                                    .font(.scaled(size: 14, weight: .semibold))
                                    .foregroundColor(.brandText)
                                    .multilineTextAlignment(.trailing)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(Radius.card)
                }
            }

            if let cautions = product.contraindications, !cautions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Label(NSLocalizedString("product_cautions", comment: ""), systemImage: "exclamationmark.triangle.fill")
                        .font(.scaled(size: 18, weight: .bold))
                        .foregroundColor(.brandText)
                    Text(cautions)
                        .font(.scaled(size: 15))
                        .foregroundColor(.brandText)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.brandBlush.opacity(0.6))
                        .cornerRadius(Radius.card)
                }
            }
        }
    }
}

// MARK: - Article Detail Component
struct ArticleDetailContent: View {
    let article: Articles

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Image & Badge
            ZStack(alignment: .topLeading) {
                RemoteImage(article.imageUrl, symbol: "newspaper.fill")
                    .frame(maxWidth: .infinity)
                    .frame(height: 250)

                Text(article.localizedType)
                    .font(.scaled(size: 12, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white)
                    .foregroundColor(.brandPrimary)
                    .cornerRadius(Radius.small)
                    .padding(20)
            }
            .cardShadow()

            Text(article.localizedTitle)
                .font(.scaled(size: 32, weight: .bold))
                .foregroundColor(.brandText)
            
            // No "Expert Advice" byline: the catalogue has no author field,
            // so the label made a claim no article could back up.
            HStack(spacing: 20) {
                if let date = article.createdAt {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                        Text(date, style: .date)
                    }
                }
            }
            .font(.scaled(size: 14, weight: .medium))
            .foregroundColor(.gray)
            
            if let readTime = article.readTime {
                Text(String(format: NSLocalizedString("min_read", comment: ""), readTime))
                    .font(.scaled(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.brandPrimary.opacity(0.1))
                    .foregroundColor(.brandPrimary)
                    .cornerRadius(Radius.small)
            }

            let body = ArticleBody(article.localizedContent ?? "")

            Text(body.text)
                .font(.scaled(size: 16))
                .foregroundColor(Color.brandText.opacity(0.8))
                .lineSpacing(6)

            if !body.sources.isEmpty {
                sourcesSection(body.sources)
            }
        }
    }

    /// Sources as tappable titles instead of raw URLs.
    private func sourcesSection(_ sources: [ArticleSource]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("article_sources")
                .font(.scaled(size: 18, weight: .bold))
                .foregroundColor(.brandText)

            ForEach(sources, id: \.self) { source in
                if let url = source.url {
                    Link(destination: url) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Image(systemName: "arrow.up.right.square")
                            Text(source.label)
                                .underline()
                                .multilineTextAlignment(.leading)
                        }
                        .font(.scaled(size: 14, weight: .medium))
                        .foregroundColor(.brandPrimary)
                    }
                    .accessibilityHint(Text("article_source_opens_browser"))
                } else {
                    Text(source.label)
                        .font(.scaled(size: 14))
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(.top, 8)
    }
}

#Preview("Product Detail") {
    DetailView(type: .product(Product(
        id: UUID(),
        name: "Hydrating Serum",
        brand: "GlowLab",
        description: "A lightweight, fast-absorbing serum.",
        descriptionTr: "Hafif, hızlı emilen bir serum.",
        imageUrl: nil,
        productType: "Serum",
        activeIngredients: "Hyaluronic Acid",
        usageTime: "Night",
        frequency: "Daily",
        contraindications: nil,
        skinTypes: ["Dry", "Normal"],
        isActive: true
    )))
}

#Preview("Article Detail") {
    DetailView(type: .news(Articles(
        id: UUID(),
        title: "10 Essential Tips for Winter Skin Care",
        titleTr: "Kış Cildi İçin 10 Temel İpucu",
        content: "Winter can be harsh on your skin...",
        contentTr: "Kış cildiniz için zorlayıcı olabilir...",
        imageUrl: nil,
        readTime: 5,
        articleType: "Tips",
        isActive: true,
        isFixed: false,
        createdAt: Date()
    )))
}
