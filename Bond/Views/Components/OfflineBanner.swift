//
//  OfflineBanner.swift
//  Bond
//
//  Offline mode indicator banner
//

import SwiftUI

struct OfflineBanner: View {
    @ObservedObject var networkMonitor = NetworkMonitor.shared

    var body: some View {
        if !networkMonitor.isConnected {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash")
                    .font(.system(size: 14, weight: .semibold))

                Text("You're offline")
                    .font(.bondCaption)
                    .fontWeight(.semibold)

                Spacer()

                Text("Some features may be limited")
                    .font(.bondMicro)
                    .foregroundColor(.white.opacity(0.8))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.bondAccentCoral.opacity(0.9))
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

// MARK: - Offline Banner Modifier

struct OfflineBannerModifier: ViewModifier {
    @ObservedObject var networkMonitor = NetworkMonitor.shared

    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            OfflineBanner(networkMonitor: networkMonitor)
                .animation(.smoothSpring, value: networkMonitor.isConnected)

            content
        }
    }
}

extension View {
    func withOfflineBanner() -> some View {
        modifier(OfflineBannerModifier())
    }
}

// MARK: - Compact Offline Indicator

struct OfflineIndicator: View {
    @ObservedObject var networkMonitor = NetworkMonitor.shared

    var body: some View {
        if !networkMonitor.isConnected {
            HStack(spacing: 6) {
                Image(systemName: "wifi.slash")
                    .font(.system(size: 12))

                Text("Offline")
                    .font(.bondMicro)
            }
            .foregroundColor(.bondAccentCoral)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.bondAccentCoral.opacity(0.15))
            .clipShape(Capsule())
        }
    }
}

// MARK: - Connection Status View

struct ConnectionStatusView: View {
    @ObservedObject var networkMonitor = NetworkMonitor.shared

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: networkMonitor.isConnected ? networkMonitor.connectionType.icon : "wifi.slash")
                .font(.system(size: 14))
                .foregroundColor(networkMonitor.isConnected ? .bondAccentTeal : .bondAccentCoral)

            VStack(alignment: .leading, spacing: 2) {
                Text(networkMonitor.isConnected ? "Connected" : "Offline")
                    .font(.bondCaption)
                    .foregroundColor(.white)

                if networkMonitor.isConnected {
                    Text(networkMonitor.connectionType.displayName)
                        .font(.bondMicro)
                        .foregroundColor(.bondTextMuted)
                }
            }

            Spacer()

            Circle()
                .fill(networkMonitor.isConnected ? Color.green : Color.bondAccentCoral)
                .frame(width: 8, height: 8)
        }
        .padding(16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

#Preview {
    ZStack {
        Color.bondBackground.ignoresSafeArea()
        VStack(spacing: 24) {
            OfflineBanner()
            OfflineIndicator()
            ConnectionStatusView()
                .padding(.horizontal)
        }
    }
}
