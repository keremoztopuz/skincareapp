//
//  MainTabView.swift
//  SkinCare
//
//  Created by Kerem Öztopuz on 20.04.2026.
//

import Foundation
import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Int = 0

    init(initialTab: Int = 0) {
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        TabView(selection: $selectedTab){
            HomeView(selectedTab: $selectedTab)
                .statusBarBackground()
                .tabItem {
                    Label(NSLocalizedString("tab_home", comment: ""), systemImage: "house")
                }
                .tag(0)
            SearchView()
                .statusBarBackground()
                .tabItem {
                    Label(NSLocalizedString("tab_search", comment: ""), systemImage: "magnifyingglass")
                }
                .tag(1)
            CameraView()
                .tabItem {
                    Label(NSLocalizedString("tab_camera", comment: ""), systemImage: "camera")
                }
                .tag(2)
            RecentsView(selectedTab: $selectedTab)
                .statusBarBackground()
                .tabItem {
                    Label(NSLocalizedString("tab_recents", comment: ""), systemImage: "book")
                }
                .tag(3)
            MoreView()
                .statusBarBackground()
                .tabItem {
                    Label(NSLocalizedString("tab_profile", comment: ""), systemImage: "person")
                }
                .tag(4)
        }
        .tint(Color.brandPrimary)
    }
}

#Preview {
    MainTabView()
}
