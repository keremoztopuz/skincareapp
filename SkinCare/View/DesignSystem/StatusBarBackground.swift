//
//  StatusBarBackground.swift
//  SkinCare
//

import SwiftUI

/// The tab screens hide the navigation bar, so nothing sits behind the
/// status bar and scrolled content runs into the clock. A zero-height inset
/// whose background extends into the top safe area paints that strip in the
/// page colour without changing any layout.
private struct StatusBarBackground: ViewModifier {
    var color: Color

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .top, spacing: 0) {
            Color.clear
                .frame(height: 0)
                .background(color)
        }
    }
}

extension View {
    /// Covers the status bar strip with `color` so scrolled content passes
    /// under it instead of overlapping the clock.
    func statusBarBackground(_ color: Color = .brandBackground) -> some View {
        modifier(StatusBarBackground(color: color))
    }
}
