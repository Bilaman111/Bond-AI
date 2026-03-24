//
//  NetworkMonitor.swift
//  Bond
//
//  Monitors network connectivity and provides offline status
//

import Foundation
import Network
import SwiftUI

final class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()

    @Published private(set) var isConnected: Bool = true
    @Published private(set) var connectionType: ConnectionType = .unknown

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")

    enum ConnectionType {
        case wifi
        case cellular
        case wired
        case unknown

        var icon: String {
            switch self {
            case .wifi: return "wifi"
            case .cellular: return "antenna.radiowaves.left.and.right"
            case .wired: return "cable.connector"
            case .unknown: return "network"
            }
        }

        var displayName: String {
            switch self {
            case .wifi: return "Wi-Fi"
            case .cellular: return "Cellular"
            case .wired: return "Wired"
            case .unknown: return "Unknown"
            }
        }
    }

    private init() {
        startMonitoring()
    }

    deinit {
        // NWPathMonitor.cancel() is thread-safe, can be called from deinit
        monitor.cancel()
    }

    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.isConnected = path.status == .satisfied

                if path.usesInterfaceType(.wifi) {
                    self?.connectionType = .wifi
                } else if path.usesInterfaceType(.cellular) {
                    self?.connectionType = .cellular
                } else if path.usesInterfaceType(.wiredEthernet) {
                    self?.connectionType = .wired
                } else {
                    self?.connectionType = .unknown
                }

                AppLogger.network.debug("Network status changed: connected=\(path.status == .satisfied), type=\(self?.connectionType.displayName ?? "unknown")")
            }
        }

        monitor.start(queue: queue)
        AppLogger.network.info("Network monitoring started")
    }

    func stopMonitoring() {
        monitor.cancel()
        AppLogger.network.info("Network monitoring stopped")
    }
}

