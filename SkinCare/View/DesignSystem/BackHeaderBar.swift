//
//  BackHeaderBar.swift
//  SkinCare
//

import SwiftUI

/// Custom navigation header: circular back button, centered title.
struct BackHeaderBar: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "arrow.left")
                    .font(.scaled(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.brandPrimary)
                    .clipShape(Circle())
            }
            .contentShape(Circle())
            .accessibilityLabel(Text(NSLocalizedString("back", comment: "")))
            Spacer()
            Text(title)
                .font(.scaled(size: 18, weight: .bold))
                .foregroundColor(.brandText)
            Spacer()
            // Balances the back button so the title stays centred.
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
}
