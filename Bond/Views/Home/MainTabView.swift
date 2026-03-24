//
//  MainTabView.swift
//  Bond
//
//  Main tab bar navigation container
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .home

    enum Tab: Int, CaseIterable {
        case home
        case calendar
        case favorites
        case settings

        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .calendar: return "bell.fill"
            case .favorites: return "heart.fill"
            case .settings: return "gearshape.fill"
            }
        }

        var title: String {
            switch self {
            case .home: return "Home"
            case .calendar: return "Upcoming"
            case .favorites: return "Favorites"
            case .settings: return "Settings"
            }
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let isIPad = geometry.size.width > 600
            let maxTabBarWidth: CGFloat = isIPad ? 400 : .infinity

            ZStack(alignment: .bottom) {
                // Content
                TabView(selection: $selectedTab) {
                    HomeView()
                        .tag(Tab.home)

                    CalendarView()
                        .tag(Tab.calendar)

                    FavoritesView()
                        .tag(Tab.favorites)

                    SettingsView()
                        .tag(Tab.settings)
                }

                // Custom Tab Bar
                customTabBar
                    .frame(maxWidth: maxTabBarWidth)
                    .padding(.horizontal, isIPad ? 0 : 0)
                    .padding(.bottom, isIPad && geometry.safeAreaInsets.bottom == 0 ? 20 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea(.keyboard)
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                Button {
                    haptic(.selection)
                    withAnimation(.smoothSpring) {
                        selectedTab = tab
                    }
                } label: {
                    ZStack {
                        // Background glow for selected tab
                        if selectedTab == tab {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.bondAccentTeal)
                                .frame(width: 48, height: 48)
                                .shadow(color: .bondAccentTeal.opacity(0.3), radius: 8, x: 0, y: 0)
                        }

                        Image(systemName: tab.icon)
                            .font(.system(size: 22, weight: selectedTab == tab ? .semibold : .regular))
                            .foregroundColor(selectedTab == tab ? .white : .bondTextMuted)
                            .frame(width: 48, height: 48)
                    }
                    .frame(maxWidth: .infinity)
                }
                .premiumButton(scale: 0.92)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 24)
        .background(
            ZStack {
                // Glass background
                Color.bondTabBar

                // Subtle gradient
                LinearGradient(
                    colors: [Color.bondBorderLight, Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 40))
        .overlay(
            RoundedRectangle(cornerRadius: 40)
                .stroke(Color.bondBorderLight, lineWidth: 1)
        )
        .shadow(color: .bondShadow, radius: 30, x: 0, y: -10)
    }
}

#Preview {
    MainTabView()
}
