import SwiftUI

struct RecentsView: View {
    // MARK: - Properties
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @Binding var selectedTab: Int
    @StateObject private var vm = RecentsViewModel()
    @State private var selectedRecord: AnalysisRecord? = nil
    @State private var isCompareMode = false
    @State private var compareRecords: [AnalysisRecord] = []
    @State private var showCompare = false
    @State private var showUpgrade = false
    /// A scan waiting for the delete confirmation. Deleting removes the photo
    /// and scores for good, so a stray swipe must not be enough.
    @State private var pendingDelete: AnalysisRecord? = nil

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color.brandBackground.ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 16) {

                        // The header and filter stay visible even when the
                        // current filter matches nothing — otherwise picking
                        // "This Week" with no scans this week would hide the
                        // only control that can switch back to "All Time".
                        // MARK: Header
                            HStack {
                                Text(NSLocalizedString("recent_analysis", comment: ""))
                                    .font(.scaled(size: 28, weight: .bold))
                                    .foregroundColor(.brandText)
                                Spacer()
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        isCompareMode.toggle()
                                        compareRecords = []
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: isCompareMode ? "xmark" : "arrow.left.arrow.right")
                                            .font(.scaled(size: 13, weight: .semibold))
                                            .accessibilityHidden(true)
                                        Text(isCompareMode ? AppStrings.cancel : AppStrings.compare)
                                            .font(.scaled(size: 14, weight: .semibold))
                                    }
                                    .foregroundColor(.brandPrimary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Color.brandBlush)
                                    .cornerRadius(Radius.card)
                                }
                                // Comparing needs two scans; with fewer the
                                // mode could never be completed.
                                .disabled(!isCompareMode && vm.records.count < 2)
                                .opacity(!isCompareMode && vm.records.count < 2 ? 0.4 : 1)
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 20)

                            if isCompareMode {
                                Text(NSLocalizedString("select_2_analyses", comment: ""))
                                    .font(.scaled(size: 14))
                                    .foregroundColor(.gray)
                                    .padding(.horizontal, 20)
                                    .transition(.opacity)
                            }

                            // MARK: Filter
                            Menu {
                                ForEach(RecordFilter.allCases, id: \.self) { filter in
                                    Button(filter.localizedTitle) { vm.selectedFilter = filter }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "calendar").font(.scaled(size: 16)).accessibilityHidden(true)
                                    Text(vm.selectedFilter.localizedTitle).font(.scaled(size: 16, weight: .medium))
                                    Spacer()
                                    Image(systemName: "chevron.down").font(.scaled(size: 14)).accessibilityHidden(true)
                                }
                                .foregroundColor(.brandText)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color.white)
                                .cornerRadius(Radius.card)
                                .cardShadow()
                            }
                            .padding(.horizontal, 20)

                        if !vm.records.isEmpty {
                            // The card bars point different ways; say which.
                            Text(NSLocalizedString("metric_direction_hint", comment: ""))
                                .font(.scaled(size: 12))
                                .foregroundColor(.gray)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 20)
                        }

                        if vm.records.isEmpty {
                            EmptyStateView(onScanTap: { selectedTab = 2 })
                        } else {
                            // MARK: Cards
                            // objectID stays valid as identity even while a
                            // deleted row animates out; the record object
                            // itself must not be hashed after deletion.
                            ForEach(vm.records, id: \.objectID) { record in
                                let isSelected = compareRecords.contains(record)
                                // The true previous scan, independent of the
                                // active filter and the free-tier truncation.
                                let delta = vm.delta(for: record)
                                SwipeToDeleteContainer(onDelete: {
                                    pendingDelete = record
                                }, disabled: isCompareMode) {
                                    Button {
                                        if isCompareMode {
                                            handleCompareSelection(record)
                                        } else {
                                            selectedRecord = record
                                        }
                                    } label: {
                                        RecordCard(record: record, isCompareMode: isCompareMode, isSelected: isSelected, delta: delta)
                                    }
                                    .buttonStyle(.plain)
                                    .animation(.spring(response: 0.2), value: isSelected)
                                }
                            }

                            // MARK: Locked Preview
                            if !vm.lockedRecords.isEmpty && !isCompareMode {
                                ZStack {
                                    VStack(spacing: 12) {
                                        ForEach(vm.lockedRecords, id: \.self) { record in
                                            RecordCard(record: record)
                                        }
                                    }
                                    .blur(radius: 8)
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)

                                    VStack(spacing: 14) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.brandBlush)
                                                .frame(width: 72, height: 72)
                                            Image(systemName: "lock.fill")
                                                .font(.scaled(size: 26))
                                                .foregroundColor(.brandPrimary)
                                        }
                                        .accessibilityHidden(true)

                                        Text(NSLocalizedString("see_all_analyses", comment: ""))
                                            .font(.scaled(size: 20, weight: .bold))
                                            .foregroundColor(.brandText)

                                        Text(NSLocalizedString("go_pro_history", comment: ""))
                                            .font(.scaled(size: 14))
                                            .foregroundColor(.gray)
                                            .multilineTextAlignment(.center)

                                        Button {
                                            showUpgrade = true
                                        } label: {
                                            HStack(spacing: 8) {
                                                Image(systemName: "crown.fill")
                                                    .font(.scaled(size: 14))
                                                    .accessibilityHidden(true)
                                                Text(NSLocalizedString("go_pro", comment: ""))
                                                    .font(.scaled(size: 16, weight: .bold))
                                            }
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 32)
                                            .padding(.vertical, 14)
                                            .background(Color.brandPrimary)
                                            .cornerRadius(Radius.card)
                                        }
                                    }
                                    .padding(.vertical, 40)
                                }
                            }

                            if isCompareMode {
                                Color.clear.frame(height: 88)
                            }
                        }
                    }
                }

            }
            // MARK: Compare bottom button
            // safeAreaInset keeps the CTA above the tab bar instead of
            // under it, and pushes the scroll content out of its way.
            .safeAreaInset(edge: .bottom) {
                if isCompareMode && compareRecords.count == 2 {
                    VStack(spacing: 0) {
                        Button {
                            showCompare = true
                        } label: {
                            Text(NSLocalizedString("compare_2", comment: ""))
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                    }
                    .background(Color.brandBackground.shadow(.drop(color: .black.opacity(0.07), radius: 8, y: -4)))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $showUpgrade) { UpgradeSheetView() }
            .alert("delete_data_failed", isPresented: $vm.deleteFailed) {
                Button(AppStrings.ok, role: .cancel) {}
            }
            .confirmationDialog(
                NSLocalizedString("delete_scan_title", comment: ""),
                isPresented: Binding(
                    get: { pendingDelete != nil },
                    set: { if !$0 { pendingDelete = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { record in
                Button(NSLocalizedString("delete", comment: ""), role: .destructive) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        vm.deleteRecord(record)
                    }
                    pendingDelete = nil
                }
                Button(AppStrings.cancel, role: .cancel) { pendingDelete = nil }
            } message: { _ in
                Text(NSLocalizedString("delete_scan_message", comment: ""))
            }
            // item-based so the pushed screen always carries the tapped
            // record; the isPresented+if-let form can push a blank page.
            .navigationDestination(item: $selectedRecord) { record in
                ResultView(record: record, isFromRecents: true) {
                    selectedRecord = nil
                }
            }
            .navigationDestination(isPresented: $showCompare) {
                if compareRecords.count == 2 {
                    CompareView(record1: compareRecords[0], record2: compareRecords[1])
                }
            }
        }
        .onAppear {
            vm.fetchRecords()
        }
        .onChange(of: subscriptionManager.isPremium) { _, _ in
            vm.fetchRecords()
            compareRecords = []
            showCompare = false
        }
    }

    private func handleCompareSelection(_ record: AnalysisRecord) {
        withAnimation(.spring(response: 0.2)) {
            if let idx = compareRecords.firstIndex(of: record) {
                compareRecords.remove(at: idx)
            } else if compareRecords.count < 2 {
                compareRecords.append(record)
            }
        }
    }

}

struct EmptyStateView: View {
    var onScanTap: () -> Void = {}

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            BrandCircleIcon(systemImage: "camera", size: 160)

            VStack(spacing: 10) {
                Text(NSLocalizedString("no_analysis_yet", comment: ""))
                    .font(.scaled(size: 24, weight: .bold))
                Text(NSLocalizedString("go_to_camera", comment: ""))
                    .font(.scaled(size: 16))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }

            Button(action: onScanTap) {
                HStack(spacing: 10) {
                    Image(systemName: "viewfinder").font(.scaled(size: 20)).accessibilityHidden(true)
                    Text(NSLocalizedString("make_first_scan", comment: "")).font(.scaled(size: 17, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 36)
                .padding(.vertical, 16)
                .background(Color.brandPrimary)
                .cornerRadius(Radius.card)
            }
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

struct SwipeToDeleteContainer<Content: View>: View {
    let onDelete: () -> Void
    let disabled: Bool
    let content: Content

    @State private var offset: CGFloat = 0
    @State private var showDeleteButton = false

    private let deleteWidth: CGFloat = 80

    init(onDelete: @escaping () -> Void, disabled: Bool = false, @ViewBuilder content: () -> Content) {
        self.onDelete = onDelete
        self.disabled = disabled
        self.content = content()
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            Button {
                // Reset before deleting: SwiftUI may reuse this container
                // for a different row once the array shrinks, and a stale
                // -80pt offset would leave that row stuck open.
                offset = 0
                showDeleteButton = false
                onDelete()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "trash.fill")
                        .font(.scaled(size: 20))
                        .accessibilityHidden(true)
                    Text(NSLocalizedString("delete", comment: ""))
                        .font(.scaled(size: 12, weight: .medium))
                }
                .foregroundColor(.white)
                .frame(width: deleteWidth)
                .frame(maxHeight: .infinity)
                .background(Color.brandPrimary)
                .cornerRadius(Radius.card)
            }
            .padding(.trailing, 20)
            .opacity(showDeleteButton ? 1 : 0)
            .accessibilityHidden(!showDeleteButton)

            content
                .offset(x: offset)
                // High priority so a horizontal drag beats the card's tap;
                // the horizontal-only checks below leave vertical drags alone.
                .highPriorityGesture(
                    DragGesture(minimumDistance: 20)
                        .onChanged { value in
                            guard !disabled else { return }
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            let translation = value.translation.width
                            if translation < 0 {
                                offset = max(translation, -deleteWidth - 20)
                            } else if showDeleteButton {
                                offset = min(-deleteWidth + translation, 0)
                            }
                        }
                        .onEnded { value in
                            guard !disabled else { return }
                            let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                if isHorizontal && value.translation.width < -40 {
                                    offset = -deleteWidth
                                    showDeleteButton = true
                                } else {
                                    offset = 0
                                    showDeleteButton = false
                                }
                            }
                        }
                )
        }
        .clipped()
        // Turning on compare mode while a row is swiped open would leave it
        // stuck open, since the drag is ignored once disabled.
        .onChange(of: disabled) { _, isDisabled in
            if isDisabled {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    offset = 0
                    showDeleteButton = false
                }
            }
        }
        // The reveal gesture is a drag, which VoiceOver and Switch Control
        // cannot perform; expose delete as a custom action instead.
        .accessibilityAction(named: Text(NSLocalizedString("delete", comment: ""))) {
            if !disabled {
                onDelete()
            }
        }
    }
}

#Preview {
    RecentsView(selectedTab: .constant(3))
}
