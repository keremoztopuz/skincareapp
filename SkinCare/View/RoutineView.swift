import SwiftUI

struct RoutineView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var vm = RoutineViewModel()
    @State private var showUpgrade = false
    @State private var selectedProduct: Product? = nil
    @State private var remindersOn = RoutineReminders.shared.isEnabled
    @State private var remindersDenied = false
    /// Held as view state so the pickers redraw the moment a time changes;
    /// RoutineReminders is the store, not something SwiftUI observes.
    @State private var reminderTimes: [RoutineReminders.Slot: Date] = Dictionary(
        uniqueKeysWithValues: RoutineReminders.Slot.allCases.map { slot in
            (slot, Calendar.current.date(from: RoutineReminders.shared.time(for: slot)) ?? Date())
        }
    )

    // Observed so the locked screen unlocks the moment the user buys Pro in
    // the upgrade sheet this very screen presents.
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    private var isPremium: Bool { subscriptionManager.isPremium }

    var body: some View {
        ZStack {
            Color.brandBackground.ignoresSafeArea()

            if !isPremium {
                premiumLockedView
            } else {
                routineContent
            }
        }
        .navigationBarHidden(true)
        .interactiveSwipeBack()
        .statusBarBackground()
        .alert("local_change_failed", isPresented: $vm.saveFailed) {
            Button(AppStrings.ok, role: .cancel) {}
        }
        .onAppear { vm.loadRoutine() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            vm.loadRoutine()
        }
        .sheet(isPresented: $showUpgrade) { UpgradeSheetView() }
        .alert("reminders_denied_title", isPresented: $remindersDenied) {
            Button(NSLocalizedString("open_settings", comment: "")) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button(AppStrings.cancel, role: .cancel) {}
        } message: {
            Text("reminders_denied_message")
        }
        .sheet(isPresented: $vm.showAddProduct) {
            ProductPickerSheet(
                productTypes: vm.addingProductTypes,
                routineTime: vm.selectedRoutineTime,
                stepOrder: vm.addingStepOrder
            ) { product in
                vm.addProductManually(
                    product: product,
                    routineTime: vm.selectedRoutineTime,
                    stepOrder: vm.addingStepOrder
                )
            }
        }
        // item-based so the sheet body always carries the tapped product;
        // the isPresented+if-let form intermittently presents blank.
        .sheet(item: $selectedProduct) { product in
            NavigationStack {
                DetailView(type: .product(product))
            }
        }
    }

    // MARK: - Routine Content

    private var routineContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {

                BackHeaderBar(title: NSLocalizedString("your_routine", comment: "")) { dismiss() }

                if !vm.pendingSuggestions.isEmpty {
                    suggestionBanner
                }

                routineTimePicker

                stepsList

                reminderCard

                Spacer(minLength: 40)
            }
            .padding(.top, 16)
        }
    }

    // MARK: - Reminders

    /// A routine is only useful if it is done; the daily nudge is what the
    /// streak on the profile depends on.
    private var reminderCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(isOn: Binding(
                get: { remindersOn },
                set: { wantsOn in
                    if wantsOn {
                        Task {
                            let granted = await RoutineReminders.shared.enable()
                            remindersOn = granted
                            remindersDenied = !granted
                        }
                    } else {
                        RoutineReminders.shared.disable()
                        remindersOn = false
                    }
                }
            )) {
                HStack(spacing: 10) {
                    Image(systemName: "bell.fill")
                        .foregroundColor(.brandPrimary)
                        .accessibilityHidden(true)
                    Text(NSLocalizedString("routine_reminders", comment: ""))
                        .font(.scaled(size: 16, weight: .semibold))
                        .foregroundColor(.brandText)
                }
            }
            .tint(.brandPrimary)

            if remindersOn {
                reminderTimeRow(title: NSLocalizedString("morning", comment: ""), slot: .morning)
                reminderTimeRow(title: NSLocalizedString("evening", comment: ""), slot: .evening)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(Radius.card)
        .cardShadow()
        .padding(.horizontal, 20)
    }

    private func reminderTimeRow(title: String, slot: RoutineReminders.Slot) -> some View {
        DatePicker(
            title,
            selection: Binding(
                get: { reminderTimes[slot] ?? Date() },
                set: { date in
                    reminderTimes[slot] = date
                    RoutineReminders.shared.setTime(
                        Calendar.current.dateComponents([.hour, .minute], from: date), for: slot)
                }
            ),
            displayedComponents: .hourAndMinute
        )
        .font(.scaled(size: 15))
        .foregroundColor(.brandText)
    }

    // MARK: - Time Picker

    private var routineTimePicker: some View {
        HStack(spacing: 0) {
            timeButton(title: NSLocalizedString("morning", comment: ""), icon: "sun.max.fill", time: "morning")
            timeButton(title: NSLocalizedString("evening", comment: ""), icon: "moon.fill", time: "evening")
        }
        .background(Color.brandBlush)
        .cornerRadius(Radius.card)
        .padding(.horizontal, 20)
    }

    private func timeButton(title: String, icon: String, time: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                vm.selectedRoutineTime = time
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.scaled(size: 16))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.scaled(size: 16, weight: .semibold))
            }
            .foregroundColor(vm.selectedRoutineTime == time ? .white : .brandText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(vm.selectedRoutineTime == time ? Color.brandPrimary : Color.clear)
            .cornerRadius(Radius.card)
        }
    }

    // MARK: - Steps List

    private var stepsList: some View {
        VStack(spacing: 16) {
            let items = vm.currentItems
            ForEach(vm.currentSteps, id: \.order) { step in
                let item = items.first(where: { $0.stepOrder == step.order })
                stepCard(step: step, item: item, number: vm.displayNumber(for: step))
            }
        }
        .padding(.horizontal, 20)
    }

    private func stepCard(step: RoutineViewModel.RoutineStep, item: RoutineItem?, number: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: step.icon)
                    .font(.scaled(size: 14))
                    .foregroundColor(.brandPrimary)
                    .accessibilityHidden(true)
                Text(step.label)
                    .font(.scaled(size: 14, weight: .semibold))
                    .foregroundColor(.brandPrimary)
                Spacer()
                if item != nil {
                    Text(String(format: NSLocalizedString("step_number_%lld", comment: ""), number))
                        .font(.scaled(size: 12, weight: .medium))
                        .foregroundColor(.gray)
                }
            }

            if let item = item {
                filledStepContent(item: item, step: step)
            } else {
                emptyStepContent(step: step)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(Radius.card)
        .cardShadow()
    }

    private func filledStepContent(item: RoutineItem, step: RoutineViewModel.RoutineStep) -> some View {
        let done = vm.isCompleted(item)
        return HStack(spacing: 14) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    vm.toggleCompleted(item)
                }
            } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.scaled(size: 24))
                    .foregroundColor(done ? .brandPrimary : .gray.opacity(0.4))
            }
            .accessibilityLabel(Text(step.label))
            .accessibilityValue(Text(item.productName ?? ""))
            .accessibilityAddTraits(done ? .isSelected : [])

            RemoteImage(item.productImageUrl, symbol: step.icon, cornerRadius: Radius.small)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.productName ?? AppStrings.unknownProduct)
                    .font(.scaled(size: 16, weight: .semibold))
                    .foregroundColor(done ? .gray : .brandText)
                    .strikethrough(done)
                    .lineLimit(1)
                if let brand = item.productBrand {
                    Text(brand)
                        .font(.scaled(size: 14))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                }
            }

            Spacer()

            Button {
                vm.removeItem(item)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.scaled(size: 20))
                    .foregroundColor(.gray.opacity(0.4))
            }
            .accessibilityLabel(Text(NSLocalizedString("delete", comment: "")))
        }
        .contentShape(Rectangle())
        // Deliberately NOT combined into one element: merging would swallow
        // the complete-toggle and delete buttons for VoiceOver users.
        .onTapGesture {
            if let productId = item.productId {
                selectedProduct = Product(
                    id: productId,
                    name: item.productName ?? "",
                    brand: item.productBrand,
                    description: nil,
                    descriptionTr: nil,
                    imageUrl: item.productImageUrl,
                    productType: item.productType,
                    activeIngredients: nil,
                    usageTime: nil,
                    frequency: nil,
                    contraindications: nil,
                    skinTypes: nil,
                    isActive: true
                )
            }
        }
    }

    private func emptyStepContent(step: RoutineViewModel.RoutineStep) -> some View {
        Button {
            vm.addingStepOrder = step.order
            // Every type the step accepts, so eye_serum products are as
            // reachable as eye_cream ones.
            vm.addingProductTypes = step.productTypes
            vm.showAddProduct = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "plus.circle.fill")
                    .font(.scaled(size: 20))
                    .accessibilityHidden(true)
                Text(String(format: NSLocalizedString("add_product_type_%@", comment: ""), step.label))
                    .font(.scaled(size: 15, weight: .medium))
            }
            .foregroundColor(Color.brandPrimary.opacity(0.6))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: Radius.card)
                    .strokeBorder(Color.brandPrimary.opacity(0.2), style: StrokeStyle(lineWidth: 1.5, dash: [8, 4]))
            )
        }
    }

    // MARK: - Suggestion Banner

    private var suggestionBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .font(.scaled(size: 16))
                    .foregroundColor(.brandPrimary)
                    .accessibilityHidden(true)
                Text(NSLocalizedString("new_recommendations", comment: ""))
                    .font(.scaled(size: 16, weight: .bold))
                    .foregroundColor(.brandText)
                Spacer()
                Text(String.localizedStringWithFormat(NSLocalizedString("products_count_%lld", comment: ""), vm.pendingSuggestions.count))
                    .font(.scaled(size: 13, weight: .medium))
                    .foregroundColor(.gray)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(vm.pendingSuggestions, id: \.id) { suggestion in
                        suggestionCard(suggestion)
                    }
                }
            }

            HStack(spacing: 12) {
                Button {
                    withAnimation { vm.acceptAllSuggestions() }
                } label: {
                    Text(NSLocalizedString("accept_all", comment: ""))
                        .font(.scaled(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.brandPrimary)
                        .cornerRadius(Radius.card)
                }

                Button {
                    withAnimation { vm.dismissAllSuggestions() }
                } label: {
                    Text(NSLocalizedString("dismiss", comment: ""))
                        .font(.scaled(size: 14, weight: .bold))
                        .foregroundColor(.brandPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.brandBlush)
                        .cornerRadius(Radius.card)
                }
            }
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(Radius.card)
        .cardShadow()
        .padding(.horizontal, 20)
    }

    private func suggestionCard(_ suggestion: RoutineSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            RemoteImage(suggestion.productImageUrl, cornerRadius: Radius.small)
                .frame(width: 80, height: 80)
            Text(suggestion.productName ?? "")
                .font(.scaled(size: 12, weight: .semibold))
                .foregroundColor(.brandText)
                .lineLimit(1)
            Text(AppStrings.localizedRoutineTime(suggestion.routineTime))
                .font(.scaled(size: 11))
                .foregroundColor(.gray)
        }
        .frame(width: 90)
    }

    // MARK: - Premium Locked

    private var premiumLockedView: some View {
        VStack(spacing: 24) {
            BackHeaderBar(title: NSLocalizedString("your_routine", comment: "")) { dismiss() }

            Spacer()

            BrandCircleIcon(systemImage: "lock.fill", size: 120)

            Text(NSLocalizedString("personalized_routine", comment: ""))
                .font(.scaled(size: 24, weight: .bold))
                .foregroundColor(.brandText)

            Text(NSLocalizedString("upgrade_for_routine", comment: ""))
                .font(.scaled(size: 16))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button {
                showUpgrade = true
            } label: {
                Text(NSLocalizedString("upgrade_to_pro", comment: ""))
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 40)

            Spacer()
        }
    }
}

// MARK: - Product Picker Sheet

struct ProductPickerSheet: View {
    let productTypes: [String]
    let routineTime: String
    let stepOrder: Int16
    let onSelect: (Product) -> Void

    @Environment(\.dismiss) var dismiss
    @State private var products: [Product] = []
    @State private var isLoading = true
    /// A failed fetch reads exactly like an empty catalogue in the picker,
    /// so the two states have to be told apart.
    @State private var loadErrorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandBackground.ignoresSafeArea()

                if isLoading {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(0..<5, id: \.self) { _ in
                                SkeletonRow(thumbnailSize: 50)
                            }
                        }
                        .padding(20)
                    }
                } else if products.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: loadErrorMessage == nil ? "tray" : "exclamationmark.icloud")
                            .font(.scaled(size: 40))
                            .foregroundColor(.gray)
                            .accessibilityHidden(true)
                        Text(loadErrorMessage ?? NSLocalizedString("no_products_found", comment: ""))
                            .font(.scaled(size: 16))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                        if loadErrorMessage != nil {
                            Button(AppStrings.tryAgain) { retry() }
                                .font(.scaled(size: 15, weight: .bold))
                                .foregroundColor(.brandPrimary)
                        }
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(products) { product in
                                Button {
                                    onSelect(product)
                                    dismiss()
                                } label: {
                                    pickerProductCard(product)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(20)
                    }
                }
            }
            .navigationTitle(String(format: NSLocalizedString("choose_product_type_%@", comment: ""), AppStrings.localizedProductType(productTypes.first ?? "")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("cancel", comment: "")) { dismiss() }
                }
            }
            .task { await load() }
        }
    }

    private func retry() {
        Task { await load() }
    }

    @MainActor
    private func load() async {
        isLoading = true
        loadErrorMessage = nil
        var fetched: [Product] = []
        for type in productTypes {
            do {
                fetched += try await CatalogueService.shared.fetchProductsByType(type)
            } catch {
                loadErrorMessage = AppStrings.loadFailureMessage(for: error)
                AppLog.error("Products by type fetch failed", error)
            }
        }
        products = fetched
        isLoading = false
    }

    private func pickerProductCard(_ product: Product) -> some View {
        HStack(spacing: 14) {
            RemoteImage(product.imageUrl, cornerRadius: Radius.small)
                .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.scaled(size: 15, weight: .semibold))
                    .foregroundColor(.brandText)
                    .lineLimit(1)
                if let brand = product.brand {
                    Text(brand)
                        .font(.scaled(size: 13))
                        .foregroundColor(.gray)
                }
            }

            Spacer()

            Image(systemName: "plus.circle.fill")
                .font(.scaled(size: 22))
                .foregroundColor(.brandPrimary)
                .accessibilityHidden(true)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(Radius.card)
        .cardShadow()
    }
}

#Preview {
    RoutineView()
}
