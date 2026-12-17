import SwiftUI
import Charts
import AVFoundation
internal import Combine
internal import CoreData

struct HomeView: View {
    @Environment(\.managedObjectContext) private var context
    @StateObject private var vm = HomeViewModel()
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @Binding var selectedTab: Int
    
    var routineTitle: String {
        vm.routineTimeKey == "morning"
            ? NSLocalizedString("morning_routine", comment: "")
            : NSLocalizedString("evening_routine", comment: "")
    }

    var routineIcon: String {
        vm.routineTimeKey == "morning" ? "sun.max.fill" : "moon.fill"
    }

    var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return NSLocalizedString("good_morning", comment: "") }
        if hour < 18 { return NSLocalizedString("good_afternoon", comment: "") }
        return NSLocalizedString("good_evening", comment: "")
    }
    
    // MARK: Main View
    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandBackground.ignoresSafeArea()
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        
                        // greeting Section
                        VStack(alignment: .leading, spacing: 4) {
                            Text(vm.userName.isEmpty ? greetingText : "\(greetingText), \(vm.userName)")
                                .font(.scaled(size: 31, weight: .bold))
                                .foregroundColor(.brandText)
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)
                            
                            Text(NSLocalizedString("lets_take_care", comment: ""))
                                .font(.scaled(size: 16, weight: .regular))
                                .foregroundColor(.gray)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        if let error = vm.errorMessage {
                            VStack(spacing: 12) {
                                // A backend fault is not a dead radio; the
                                // glyph has to match the message.
                                Image(systemName: error == AppStrings.internetConnectionRequired
                                      ? "wifi.slash"
                                      : "exclamationmark.icloud")
                                    .font(.scaled(size: 24))
                                    .foregroundColor(.gray)
                                    .accessibilityHidden(true)
                                Text(error)
                                    .font(.scaled(size: 14))
                                    .foregroundColor(.gray)
                                Button(AppStrings.tryAgain) {
                                    Task { await vm.fetchAllCloudData() }
                                }
                                .font(.scaled(size: 14, weight: .bold))
                                .foregroundColor(.brandPrimary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        }
                        
                        // analysis Button
                        Button(action: {
                            selectedTab = 2
                        }) {
                            ZStack {
                                RoundedRectangle(cornerRadius: Radius.card)
                                    .fill(Color.brandBlush)
                                    .frame(height: 210)

                                Circle()
                                    .fill(Color.brandPrimary)
                                    .frame(width: 142, height: 142)
                                    .overlay {
                                        VStack(spacing: 10) {
                                            Image(systemName: "sparkles")
                                                .font(.scaled(size: 44, weight: .medium))
                                                .foregroundColor(.white)
                                                .accessibilityHidden(true)

                                            Text(NSLocalizedString("skin_analysis", comment: ""))
                                                .foregroundColor(.white)
                                                .font(.scaled(size: 15, weight: .bold))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.85)
                                        }
                                    }
                            }
                            .cardShadow()
                        }
                        .padding(.horizontal, 20)
                        
                        // skin health grid
                        VStack(alignment: .leading, spacing: 16) {
                            Text(NSLocalizedString("your_latest_scan", comment: ""))
                                .font(.scaled(size: 18, weight: .bold))
                                .foregroundColor(.brandText)

                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 12),
                                    GridItem(.flexible(), spacing: 12)
                                ],
                                spacing: 12
                            ) {
                                MetricCard(value: vm.hasStatistics ? "\(vm.latestOverallScore)" : "—", label: AppStrings.overallScore, progress: vm.hasStatistics ? Double(vm.latestOverallScore) : nil, change: vm.overallChange)
                                MetricCard(value: vm.hasStatistics ? ScoreFormat.percent(vm.latestHydration) : "—", label: AppStrings.hydration, progress: vm.hasStatistics ? Double(vm.latestHydration) : nil)
                                MetricCard(value: vm.hasStatistics ? ScoreFormat.percent(vm.latestOiliness) : "—", label: AppStrings.oiliness, progress: vm.hasStatistics ? Double(vm.latestOiliness) : nil)
                                MetricCard(value: vm.hasStatistics ? ScoreFormat.percent(vm.latestInflammation) : "—", label: AppStrings.inflammation, progress: vm.hasStatistics ? Double(vm.latestInflammation) : nil)
                            }

                            // The four bars look alike but point different
                            // ways: say which direction is good.
                            if vm.hasStatistics {
                                Text(NSLocalizedString("metric_direction_hint", comment: ""))
                                    .font(.scaled(size: 12))
                                    .foregroundColor(.gray)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.horizontal, 20)

                        // score trend
                        ScoreTrendSection(points: vm.scoreTrend) { selectedTab = 2 }
                            .padding(.horizontal, 20)
                        
                        // routine card
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text(NSLocalizedString("your_routine", comment: ""))
                                    .font(.scaled(size: 18, weight: .bold))
                                    .foregroundColor(.brandText)

                                Spacer()

                                // Routine is a Pro screen; a chip inviting free
                                // users to "new suggestions" only led to a lock.
                                if vm.pendingSuggestionCount > 0 && subscriptionManager.isPremium {
                                    NavigationLink(destination: RoutineView()) {
                                        Text(String.localizedStringWithFormat(NSLocalizedString("new_suggestions_%lld", comment: ""), vm.pendingSuggestionCount))
                                            .font(.scaled(size: 12, weight: .semibold))
                                            .foregroundColor(.brandPrimary)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color.brandBlush)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            NavigationLink(destination: RoutineView()) {
                                HStack(alignment: .center, spacing: 16) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(routineTitle)
                                            .font(.scaled(size: 22, weight: .bold))
                                            .lineLimit(2)
                                            .minimumScaleFactor(0.85)

                                        if vm.routineSteps.isEmpty {
                                            Text(NSLocalizedString("tap_to_setup_routine", comment: ""))
                                                .font(.scaled(size: 14, weight: .medium))
                                                .multilineTextAlignment(.leading)
                                                .fixedSize(horizontal: false, vertical: true)
                                                .opacity(0.9)
                                        } else {
                                            Text(String(format: NSLocalizedString("routine_steps_done_%lld_%lld", comment: ""), vm.completedStepCount, vm.routineSteps.count))
                                                .font(.scaled(size: 14, weight: .medium))
                                                .opacity(0.9)
                                        }
                                    }

                                    Spacer(minLength: 16)

                                    Image(systemName: routineIcon)
                                        .font(.scaled(size: 22, weight: .semibold))
                                        .frame(width: 34, height: 34)
                                        .background(Color.white.opacity(0.16))
                                        .accessibilityHidden(true)
                                        .clipShape(Circle())

                                    Image(systemName: "chevron.right")
                                        .font(.scaled(size: 14, weight: .semibold))
                                        .opacity(0.7)
                                        .accessibilityHidden(true)
                                }
                                .contentShape(Rectangle())
                                .foregroundColor(.white)
                                .padding(20)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.brandPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: Radius.card))
                                .cardShadow()
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 20)
                        
                        // products horizontal list
                        // Hidden when loading finished with nothing to show,
                        // rather than a title over an empty row.
                        if vm.isLoading || !vm.products.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(NSLocalizedString(vm.productsArePersonalized ? "recommended_products" : "products_title", comment: ""))
                                .font(.scaled(size: 18, weight: .bold))
                                .foregroundColor(.brandText)
                                .padding(.horizontal, 20)

                            if vm.isLoading && vm.products.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(0..<3, id: \.self) { _ in
                                            SkeletonCard(width: 172, height: 222, imageHeight: 132)
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(vm.products) { product in
                                            NavigationLink(destination: DetailView(type: .product(product))) {
                                                ProductCard(product: product)
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                        }
                        }

                        // articles horizontal list
                        if vm.isLoading || !vm.articles.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(NSLocalizedString("latest_articles", comment: ""))
                                    .font(.scaled(size: 18, weight: .bold))
                                    .foregroundColor(.brandText)
                                Spacer()
                                if !vm.articles.isEmpty {
                                    NavigationLink(destination: ArticlesListView(articles: vm.articles)) {
                                        Text(NSLocalizedString("see_all", comment: ""))
                                            .font(.scaled(size: 15, weight: .semibold))
                                            .foregroundColor(.brandPrimary)
                                            .frame(minHeight: 44)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)

                            if vm.isLoading && vm.articles.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(0..<2, id: \.self) { _ in
                                            SkeletonCard(width: 282, height: 246, imageHeight: 148)
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(vm.articles) { article in
                                            NavigationLink(destination: DetailView(type: .news(article))) {
                                                ArticleCard(article: article)
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                        }
                        }
                        
                        // bottom spacing
                        Color.clear.frame(height: 20)
                    }
                }
            }
        }
        .onAppear {
            vm.fetchNames()
            vm.fetchStatistics()
            vm.fetchRoutineSummary()
            Task { await vm.refreshRecommendations() }
        }
        // An app left open across the 18:00 boundary would otherwise keep
        // showing the morning routine with stale completion state.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            vm.fetchStatistics()
            vm.fetchRoutineSummary()
            // Picks up a personalization that failed while offline.
            Task { await vm.refreshRecommendations() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave, object: context)) { _ in
            vm.fetchStatistics()
            Task { await vm.refreshRecommendations() }
        }
    }

}

// MARK: - Subviews
struct ScoreTrendSection: View {
    let points: [ScoreTrendPoint]
    let onScan: () -> Void

    private var dateRange: ClosedRange<Date> {
        let first = points.first?.date ?? Date()
        let last = points.last?.date ?? first
        return first == last ? first.addingTimeInterval(-43200)...last.addingTimeInterval(43200) : first...last
    }

    private var axisDates: [Date] {
        points.reduce(into: []) { dates, point in
            if dates.last.map({ Calendar.current.isDate($0, inSameDayAs: point.date) }) != true {
                dates.append(point.date)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("score_trend")
                .font(.scaled(size: 18, weight: .bold))
                .foregroundColor(.brandText)

            if points.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("score_trend_empty")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(AppStrings.skinAnalysis, action: onScan)
                        .foregroundStyle(Color.brandPrimary)
                        .frame(minHeight: 44)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white, in: RoundedRectangle(cornerRadius: Radius.card))
            } else {
                Chart(points) { point in
                    if points.count > 1 {
                        LineMark(x: .value(NSLocalizedString("chart_axis_date", comment: ""), point.date), y: .value(NSLocalizedString("chart_axis_score", comment: ""), point.score))
                            .foregroundStyle(Color.brandPrimary)
                            .interpolationMethod(.linear)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                    PointMark(x: .value(NSLocalizedString("chart_axis_date", comment: ""), point.date), y: .value(NSLocalizedString("chart_axis_score", comment: ""), point.score))
                        .foregroundStyle(Color.brandPrimary)
                        .symbolSize(36)
                        .accessibilityLabel(Text(point.date, style: .date))
                        .accessibilityValue(Text("\(ScoreFormat.whole(point.score))/100"))
                }
                .chartYScale(domain: 0...100)
                .chartXScale(domain: dateRange)
                .chartXAxis {
                    AxisMarks(values: axisDates) { _ in
                        AxisValueLabel(format: .dateTime.day().month())
                            .font(.scaled(size: 11))
                            .foregroundStyle(Color.gray)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: [0, 50, 100]) { _ in
                        AxisGridLine().foregroundStyle(Color.brandBlush)
                        AxisValueLabel()
                            .font(.scaled(size: 11))
                            .foregroundStyle(Color.gray)
                    }
                }
                .frame(height: 160)
                .padding(16)
                .background(Color.white, in: RoundedRectangle(cornerRadius: Radius.card))
                .cardShadow()
                if points.count == 1 {
                    Text("score_trend_single")
                        .font(.scaled(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct MetricCard: View {
    let value: String
    let label: String
    var progress: Double? = nil
    /// Change since the previous scan, higher is better. Same chip as the
    /// history cards; hidden when there is no earlier scan or no change.
    var change: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(value)
                        .font(.scaled(size: 25, weight: .bold))
                        .foregroundColor(.brandPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    if let change, change != 0 {
                        HStack(spacing: 2) {
                            Image(systemName: change > 0 ? "arrow.up" : "arrow.down")
                                .font(.scaled(size: 10, weight: .bold))
                            Text("\(abs(change))")
                                .font(.scaled(size: 12, weight: .bold))
                        }
                        .foregroundColor(change > 0 ? .brandPositive : .brandNegative)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background((change > 0 ? Color.brandPositive : Color.brandNegative).opacity(0.1))
                        .cornerRadius(Radius.small)
                        .accessibilityLabel(Text(String.localizedStringWithFormat(
                            NSLocalizedString("change_since_last_scan_%lld", comment: ""), change)))
                    }
                }

                Text(label)
                    .font(.scaled(size: 13, weight: .medium))
                    .foregroundColor(.gray)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }

            if let progress {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: Radius.small)
                            .fill(Color.brandBlush)
                            .frame(height: 4)
                        RoundedRectangle(cornerRadius: Radius.small)
                            .fill(Color.brandPrimary)
                            .frame(width: geo.size.width * (min(max(progress, 0), 100) / 100), height: 4)
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        // minHeight, not height: larger text sizes need room to grow.
        .frame(minHeight: 96)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
        .cardShadow()
    }
}

struct ProductCard: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RemoteImage(product.imageUrl)
                .frame(width: 148, height: 132)

            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.scaled(size: 15, weight: .bold))
                    .foregroundColor(.brandText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(product.brand ?? AppStrings.unknownBrand)
                    .font(.scaled(size: 13, weight: .medium))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(width: 172, alignment: .top)
        .frame(minHeight: 222, alignment: .top)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
        .cardShadow()
    }
}

struct ArticleCard: View {
    let article: Articles

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RemoteImage(article.imageUrl, symbol: "newspaper.fill")
                .frame(width: 258, height: 148)

            VStack(alignment: .leading, spacing: 4){
                Text(article.localizedTitle)
                    .font(.scaled(size: 15, weight: .bold))
                    .foregroundColor(.brandText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(article.localizedContent ?? "")
                    .font(.scaled(size: 13, weight: .regular))
                    .foregroundColor(.gray)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(width: 282, alignment: .top)
        .frame(minHeight: 246, alignment: .top)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
        .cardShadow()
    }
}

#Preview {
    HomeView(selectedTab: .constant(0))
}
