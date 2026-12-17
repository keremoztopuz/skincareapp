import SwiftUI
import RevenueCat

/// Where the paywall is being shown from. It is the same screen everywhere —
/// only its headline, its sheet chrome, and what leaving it means change.
enum PaywallContext {
    /// The onboarding step. Not a sheet: there is nothing to dismiss back to,
    /// so this one advances the app flow itself via `onFlowStep`.
    case onboarding
    /// A sheet from Settings or one of the locked Pro surfaces.
    case upgrade
    /// A sheet thrown when the free monthly scan quota is spent.
    case scanLimit
}

struct UpgradeSheetView: View {
    var context: PaywallContext = .upgrade

    /// Set only by the onboarding step, which owns a flow transition instead
    /// of a dismissal. `true` when the user bought or restored Pro.
    /// A closure rather than an `@EnvironmentObject` so the five sheet call
    /// sites cannot crash on a missing environment value.
    var onFlowStep: ((Bool) -> Void)? = nil

    @Environment(\.dismiss) var dismiss
    @State private var isPurchasing = false
    @State private var showSuccess = false
    @State private var purchaseError: String?
    /// Not every message is a failure: a pending Ask to Buy and "nothing to
    /// restore" are outcomes, and read wrong under "Purchase error".
    @State private var purchaseAlertTitle: String = AppStrings.purchaseError
    @State private var weeklyPackage: Package?
    @State private var lifetimePackage: Package?
    @State private var isLoadingPrices = false
    @State private var priceLoadFailed = false
    private var priceText: String { weeklyPackage?.storeProduct.localizedPriceString ?? "—" }
    private var lifetimePriceText: String { lifetimePackage?.storeProduct.localizedPriceString ?? "—" }
    private var selectedPackage: Package? { selectedPlan == .weekly ? weeklyPackage : lifetimePackage }
    @State private var trial: SubscriptionManager.TrialPeriod?
    @State private var selectedPlan: Plan = .weekly

    enum Plan {
        case weekly, lifetime
    }

    var body: some View {
        ZStack {
            Color.brandBackground.ignoresSafeArea()

            // One still screen: the plans and every action are pinned to the
            // bottom, so "continue free" is never below the fold. Only the
            // pitch above them can scroll, and only when it cannot fit
            // (iPhone SE with large text).
            VStack(spacing: 0) {
                // The largest size that fits wins, and its spacers share out
                // whatever height is left, so a tall phone never shows one
                // hole above the plans. Scrolling is the last resort (SE with
                // large text), and only for the pitch: the actions stay put.
                ViewThatFits(in: .vertical) {
                    pitch(isCompact: false, isRoomy: true, flexible: true)
                    pitch(isCompact: false, isRoomy: false, flexible: true)
                    pitch(isCompact: true, isRoomy: false, flexible: true)
                    ScrollView {
                        pitch(isCompact: true, isRoomy: false, flexible: false)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }

                // MARK: Plan picker
                VStack(spacing: 8) {
                    planRow(
                        plan: .weekly,
                        title: AppStrings.pro,
                        price: priceText,
                        period: AppStrings.perWeek,
                        badgeKey: nil
                    )
                    planRow(
                        plan: .lifetime,
                        title: NSLocalizedString("lifetime_plan", comment: ""),
                        price: lifetimePriceText,
                        period: NSLocalizedString("one_time", comment: ""),
                        badgeKey: "best_value"
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 8)

                // MARK: Price and renewal disclosure
                Text(disclosureText)
                    .font(.scaled(size: 12))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)

                // MARK: Buy button
                // The loading spinner lives inside the button: a row of its
                // own would change the height and make the pitch jump a size
                // when the prices arrive.
                if !isLoadingPrices && (priceLoadFailed || selectedPackage == nil) {
                    Button(AppStrings.tryAgain, action: loadPrices)
                        .padding(.bottom, 8)
                }
                Button {
                    purchase(plan: selectedPlan)
                } label: {
                    HStack(spacing: 10) {
                        if isPurchasing || isLoadingPrices {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.85)
                        } else {
                            Image(systemName: "crown.fill")
                                .font(.scaled(size: 17))
                            Text(buyButtonTitle)
                        }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isPurchasing || isLoadingPrices || selectedPackage == nil)
                .padding(.horizontal, 20)

                // MARK: Continue free
                Button {
                    finish(isPremium: false)
                } label: {
                    Text(NSLocalizedString("continue_with_free", comment: ""))
                        .font(.scaled(size: 15, weight: .medium))
                        .foregroundColor(.brandText.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                }

                // MARK: Restore + legal, one line
                HStack(spacing: 6) {
                    Button {
                        restore()
                    } label: {
                        Text(NSLocalizedString("restore_purchases", comment: ""))
                    }
                    .disabled(isPurchasing)
                    Text("·")
                    LegalFooter()
                }
                .font(.scaled(size: 12))
                .foregroundColor(.gray)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 20)
                .padding(.bottom, 6)
            }
        }
        .presentationDetents(isSheet ? [.large] : [])
        .onAppear { loadPrices() }
        .alert(purchaseAlertTitle, isPresented: Binding(
            get: { purchaseError != nil },
            set: { if !$0 { purchaseError = nil } }
        )) {
            Button(AppStrings.ok, role: .cancel) {}
        } message: {
            Text(purchaseError ?? "")
        }
        .overlay {
            if showSuccess {
                successOverlay
            }
        }
    }

    // MARK: - Pitch

    /// Crown, title and feature list. With `flexible`, spacers between the
    /// sections take the spare height so a tall phone reads as one full page.
    @ViewBuilder
    private func pitch(isCompact: Bool, isRoomy: Bool, flexible: Bool) -> some View {
        VStack(spacing: 0) {
            // MARK: Drag handle
            // Sheets only: as a flow step there is nothing to drag away.
            if isSheet {
                RoundedRectangle(cornerRadius: Radius.small)
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)
                    .padding(.bottom, 14)
            } else {
                Color.clear.frame(height: 8)
            }
            if flexible { Spacer(minLength: 0) }

            // MARK: Icon
            BrandCircleIcon(systemImage: "crown.fill", size: isCompact ? 48 : (isRoomy ? 96 : 80))
                .padding(.bottom, isCompact ? 8 : (isRoomy ? 16 : 12))

            // MARK: Title
            VStack(spacing: isRoomy ? 8 : 6) {
                Text(title)
                    .font(.scaled(size: isCompact ? 22 : (isRoomy ? 28 : 26), weight: .bold))
                    .foregroundColor(.brandText)
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(.scaled(size: 15))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, isCompact ? 8 : (isRoomy ? 20 : 18))
            if flexible { Spacer(minLength: 0) }

            // MARK: Feature list
            VStack(spacing: 0) {
                ForEach(Array(ProFeature.allCases.enumerated()), id: \.element) { index, feature in
                    if index > 0 { Divider().padding(.horizontal, 20) }
                    featureRow(icon: feature.icon, text: feature.title, isCompact: isCompact, isRoomy: isRoomy)
                }
            }
            .background(Color.white)
            .cornerRadius(Radius.card)
            .cardShadow()
            .padding(.horizontal, 20)
            .padding(.bottom, isRoomy ? 12 : 8)
            if flexible { Spacer(minLength: 0) }
        }
    }

    // MARK: - Context
    private var isSheet: Bool { context != .onboarding }

    private var title: String {
        switch context {
        case .scanLimit: return AppStrings.scanLimitReached
        case .onboarding, .upgrade: return NSLocalizedString("upgrade_to_pro", comment: "")
        }
    }

    private var subtitle: String {
        switch context {
        case .scanLimit:
            return String(
                format: NSLocalizedString("free_scans_used", comment: ""),
                SubscriptionManager.shared.freeMonthlyLimit
            )
        case .onboarding, .upgrade:
            return NSLocalizedString("unlock_full_capabilities", comment: "")
        }
    }

    /// The single exit point. A flow step hands control back to the app state
    /// machine; a sheet just closes. Calling `dismiss()` in the onboarding
    /// context would strand the user on a screen nothing presented.
    private func finish(isPremium: Bool) {
        if let onFlowStep {
            onFlowStep(isPremium)
        } else {
            dismiss()
        }
    }

    // MARK: - Plan copy
    /// Trial wording only appears when the App Store actually offers one.
    private var buyButtonTitle: String {
        switch selectedPlan {
        case .lifetime:
            return NSLocalizedString("get_lifetime_access", comment: "")
        case .weekly:
            if let trial {
                return trial.startCTA
            }
            return NSLocalizedString("upgrade_now", comment: "")
        }
    }

    private var disclosureText: String {
        guard selectedPackage != nil else { return NSLocalizedString("purchase_prices_unavailable", comment: "") }
        switch selectedPlan {
        case .lifetime:
            return String(format: NSLocalizedString("one_time_price_%@", comment: ""), lifetimePriceText)
        case .weekly:
            let key = trial == nil ? "price_weekly_%@" : "then_price_weekly_%@"
            return String(format: NSLocalizedString(key, comment: ""), priceText)
        }
    }

    // MARK: - Plan Row
    private func planRow(plan: Plan, title: String, price: String, period: String, badgeKey: String?) -> some View {
        let isSelected = selectedPlan == plan

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedPlan = plan
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.brandPrimary : Color.gray.opacity(0.3), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(Color.brandPrimary)
                            .frame(width: 12, height: 12)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.scaled(size: 16, weight: .bold))
                            .foregroundColor(.brandText)

                        if let badgeKey {
                            Text(NSLocalizedString(badgeKey, comment: ""))
                                .font(.scaled(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.brandPrimary)
                                .cornerRadius(Radius.small)
                        }
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(price)
                            .font(.scaled(size: 17, weight: .bold))
                            .foregroundColor(.brandPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(period)
                            .font(.scaled(size: 13))
                            .foregroundColor(.gray)
                    }
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Color.white)
            .cornerRadius(Radius.card)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card)
                    .stroke(isSelected ? Color.brandPrimary : Color.gray.opacity(0.15), lineWidth: isSelected ? 2 : 1)
            )
            .cardShadow()
        }
        .buttonStyle(PlainButtonStyle())
        // The radio dot is only visual; VoiceOver needs the state too.
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Feature Row
    private func featureRow(icon: String, text: String, isCompact: Bool, isRoomy: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.scaled(size: 16))
                .foregroundColor(.brandPrimary)
                .frame(width: 22)
                .accessibilityHidden(true)
            Text(text)
                .font(.scaled(size: 14, weight: .medium))
                .foregroundColor(.brandText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, isCompact ? 6 : (isRoomy ? 12 : 11))
    }

    // MARK: - Success overlay
    private var successOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 16) {
                ZStack {
                    Circle().fill(Color.white).frame(width: 80, height: 80)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.scaled(size: 52))
                        .foregroundColor(.brandPrimary)
                }
                Text(NSLocalizedString("welcome_to_pro", comment: ""))
                    .font(.scaled(size: 22, weight: .bold))
                    .foregroundColor(.white)
                Text(NSLocalizedString("all_features_now_unlocked", comment: ""))
                    .font(.scaled(size: 15))
                    .foregroundColor(.white.opacity(0.85))
            }
        }
    }

    // MARK: - Localized prices
    /// The displayed package is also the package purchased.
    private func loadPrices() {
        guard !isLoadingPrices else { return }
        guard Purchases.isConfigured else { priceLoadFailed = true; return }
        isLoadingPrices = true
        priceLoadFailed = false
        trial = nil
        weeklyPackage = nil
        lifetimePackage = nil
        Task { @MainActor in
            defer { isLoadingPrices = false }
            do {
                let offering = try await Purchases.shared.offerings().current
                let weekly = offering?.weekly
                let lifetime = offering?.lifetime
                if let weekly {
                    let eligibility = await Purchases.shared.checkTrialOrIntroDiscountEligibility(product: weekly.storeProduct)
                    trial = SubscriptionManager.trialPeriod(in: weekly.storeProduct, eligibility: eligibility)
                }
                weeklyPackage = weekly
                lifetimePackage = lifetime
                priceLoadFailed = weekly == nil || lifetime == nil
            } catch {
                priceLoadFailed = true
                AppLog.error("Paywall products failed to load", error)
            }
        }
    }

    // MARK: - Purchase logic
    private func purchase(plan: Plan) {
        guard !isPurchasing, !isLoadingPrices,
              let package = plan == .weekly ? weeklyPackage : lifetimePackage else { return }
        isPurchasing = true
        purchaseError = nil
        Purchases.shared.purchase(package: package) { transaction, info, error, userCancelled in
            DispatchQueue.main.async {
                isPurchasing = false
                if userCancelled { return }
                if let error = error {
                    purchaseAlertTitle = AppStrings.purchaseError
                    purchaseError = String(format: NSLocalizedString("purchase_error_failed_%@", comment: ""), error.localizedDescription)
                    return
                }

                // Only the entitlement unlocks Pro. A non-nil transaction
                // alone can be deferred (Ask to Buy) or not yet synced,
                // and would be revoked on the next status check anyway.
                let entitled = info?.entitlements[SubscriptionManager.proEntitlementID]?.isActive == true
                if entitled {
                    SubscriptionManager.shared.isPremium = true
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { showSuccess = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        finish(isPremium: true)
                    }
                } else if transaction != nil {
                    purchaseAlertTitle = NSLocalizedString("purchase_pending_title", comment: "")
                    purchaseError = NSLocalizedString("purchase_pending_message", comment: "")
                }
            }
        }
    }

    private func restore() {
        isPurchasing = true
        purchaseError = nil
        Purchases.shared.restorePurchases { info, error in
            DispatchQueue.main.async {
                isPurchasing = false
                if let error = error {
                    purchaseAlertTitle = AppStrings.purchaseError
                    purchaseError = String(format: NSLocalizedString("purchase_error_restore_failed_%@", comment: ""), error.localizedDescription)
                    return
                }
                if info?.entitlements[SubscriptionManager.proEntitlementID]?.isActive == true {
                    SubscriptionManager.shared.isPremium = true
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { showSuccess = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        finish(isPremium: true)
                    }
                } else {
                    purchaseAlertTitle = NSLocalizedString("restore_purchases", comment: "")
                    purchaseError = NSLocalizedString("restore_no_subscription", comment: "")
                }
            }
        }
    }
}

#Preview("Sheet") {
    UpgradeSheetView()
}

#Preview("Scan limit") {
    UpgradeSheetView(context: .scanLimit)
}

#Preview("Onboarding") {
    UpgradeSheetView(context: .onboarding) { _ in }
}
