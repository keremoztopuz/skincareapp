import SwiftUI

struct AIConsentView: View {
    @Environment(\.dismiss) private var dismiss
    let onAccept: () -> Void
    @State private var showNotice = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Same nested-circle mark and type scale as the rest
                    // of the app, so the consent step does not look like a
                    // system sheet dropped into it.
                    BrandCircleIcon(systemImage: "hand.raised.fill", size: 96)
                        .frame(maxWidth: .infinity)
                    Text("ai_consent_title")
                        .font(.scaled(size: 24, weight: .bold))
                        .foregroundColor(.brandText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("ai_consent_body")
                        .font(.scaled(size: 16))
                        .foregroundColor(.brandText)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("ai_consent_storage")
                        .font(.scaled(size: 14))
                        .foregroundColor(.gray)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(Radius.card)
                    // The medical notice sits on the one screen every user
                    // passes before their first score, not only in Settings.
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.scaled(size: 15))
                                .foregroundColor(.brandPrimary)
                                .accessibilityHidden(true)
                            Text("disclaimer_medical")
                                .font(.scaled(size: 14))
                                .foregroundColor(.brandText)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Button { showNotice = true } label: {
                            Text("important_notice")
                                .font(.scaled(size: 14, weight: .semibold))
                                .foregroundColor(.brandPrimary)
                                .underline()
                                .frame(minHeight: 44, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.brandBlush)
                    .cornerRadius(Radius.card)
                    LegalFooter()
                    Button("ai_consent_accept") {
                        UserDefaults.standard.set(true, forKey: AIAnalysisConsent.key)
                        onAccept()
                        dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button("ai_consent_decline", role: .cancel) { dismiss() }
                        .font(.scaled(size: 16, weight: .semibold))
                        .foregroundColor(.brandPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .padding(24)
            }
            .background(Color.brandBackground)
        }
        .sheet(isPresented: $showNotice) { DisclaimerView() }
    }
}
