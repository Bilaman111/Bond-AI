//
//  APIConfig.swift
//  Bond
//
//  API configuration and security constants
//

import Foundation

/// Centralized API configuration
enum APIConfig {
    /// Bond API key for authenticating with Supabase edge functions
    /// This key should be set as an environment variable in Supabase: BOND_API_KEY
    /// Generate a secure key using: openssl rand -base64 32
    static let bondAPIKey: String = {
        // In production, this should be loaded from a secure configuration
        // For now, using a placeholder that matches the Supabase secret
        return Bundle.main.object(forInfoDictionaryKey: "BOND_API_KEY") as? String ?? ""
    }()

    /// Base URL for Supabase edge functions
    static let supabaseBaseURL = "https://aciewewldntxdzpvzahs.supabase.co/functions/v1"

    /// API request timeout in seconds
    static let requestTimeout: TimeInterval = 30

    /// Add authentication headers to a request
    static func addAuthHeaders(to request: inout URLRequest) {
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !bondAPIKey.isEmpty {
            request.setValue(bondAPIKey, forHTTPHeaderField: "x-bond-api-key")
        }
    }
}
