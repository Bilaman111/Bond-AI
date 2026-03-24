//
//  LocationService.swift
//  Bond
//
//  Manages user location for location-based suggestions
//

import Foundation
import CoreLocation
import SwiftUI

class LocationService: NSObject, ObservableObject {
    static let shared = LocationService()

    @Published var currentCity: String = ""
    @Published var isLoadingLocation = false
    @Published var locationError: String?

    // Stored location (user can manually select)
    @AppStorage("selectedCity") var selectedCity: String = ""
    @AppStorage("useCurrentLocation") var useCurrentLocation: Bool = true

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()

    // Popular cities for manual selection
    static let popularCities = [
        "New York, NY",
        "Los Angeles, CA",
        "Chicago, IL",
        "Houston, TX",
        "Phoenix, AZ",
        "San Francisco, CA",
        "Seattle, WA",
        "Miami, FL",
        "Boston, MA",
        "Denver, CO",
        "Austin, TX",
        "San Diego, CA",
        "Toronto, ON",
        "Vancouver, BC",
        "London, UK",
        "Paris, France",
        "Tokyo, Japan",
        "Sydney, Australia"
    ]

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    // MARK: - Public Methods

    /// Get the effective city (selected or current)
    var effectiveCity: String {
        if useCurrentLocation && !currentCity.isEmpty {
            return currentCity
        }
        return selectedCity.isEmpty ? "your area" : selectedCity
    }

    /// Request location permission and get current location
    func requestLocation() {
        isLoadingLocation = true
        locationError = nil

        let status = locationManager.authorizationStatus

        switch status {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .denied, .restricted:
            isLoadingLocation = false
            locationError = "Location access denied. Please enable in Settings."
            useCurrentLocation = false
        @unknown default:
            isLoadingLocation = false
        }
    }

    /// Set a manual city selection
    func selectCity(_ city: String) {
        selectedCity = city
        useCurrentLocation = false
    }

    /// Switch to using current location
    func useDeviceLocation() {
        useCurrentLocation = true
        requestLocation()
    }

    // MARK: - Private Methods

    private func reverseGeocode(_ location: CLLocation) {
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            Task { @MainActor in
                self?.isLoadingLocation = false

                if let error = error {
                    self?.locationError = "Could not determine location"
                    AppLogger.error("Geocoding failed", category: AppLogger.app)
                    return
                }

                if let placemark = placemarks?.first {
                    let city = placemark.locality ?? placemark.administrativeArea ?? "Unknown"
                    let state = placemark.administrativeArea ?? ""
                    let country = placemark.isoCountryCode ?? ""

                    // Format: "City, State" or "City, Country"
                    if country == "US" || country == "CA" {
                        self?.currentCity = state.isEmpty ? city : "\(city), \(state)"
                    } else {
                        self?.currentCity = "\(city), \(placemark.country ?? country)"
                    }
                }
            }
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        Task { @MainActor in
            reverseGeocode(location)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            isLoadingLocation = false
            locationError = "Could not get location"
            AppLogger.error("Location request failed", category: AppLogger.app)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            let status = manager.authorizationStatus

            if status == .authorizedWhenInUse || status == .authorizedAlways {
                if useCurrentLocation {
                    manager.requestLocation()
                }
            } else if status == .denied {
                isLoadingLocation = false
                useCurrentLocation = false
            }
        }
    }
}

