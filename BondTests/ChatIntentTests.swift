//
//  ChatIntentTests.swift
//  BondTests
//
//  Unit tests for ChatIntent enum
//

import Testing
import Foundation
@testable import Bond

struct ChatIntentTests {

    // MARK: - Raw Value Tests

    @Test func chatIntentRawValues() {
        #expect(ChatIntent.calm.rawValue == "calm")
        #expect(ChatIntent.flirty.rawValue == "flirty")
        #expect(ChatIntent.direct.rawValue == "direct")
    }

    // MARK: - Display Name Tests

    @Test func chatIntentDisplayNames() {
        #expect(ChatIntent.calm.displayName == "Calm")
        #expect(ChatIntent.flirty.displayName == "Flirty")
        #expect(ChatIntent.direct.displayName == "Direct")
    }

    // MARK: - Icon Tests

    @Test func chatIntentIcons() {
        #expect(ChatIntent.calm.icon == "leaf.fill")
        #expect(ChatIntent.flirty.icon == "heart.fill")
        #expect(ChatIntent.direct.icon == "bolt.fill")
    }

    // MARK: - Description Tests

    @Test func chatIntentDescriptions() {
        #expect(ChatIntent.calm.description == "Relaxed and thoughtful")
        #expect(ChatIntent.flirty.description == "Playful and charming")
        #expect(ChatIntent.direct.description == "Clear and confident")
    }

    // MARK: - CaseIterable Tests

    @Test func chatIntentAllCases() {
        #expect(ChatIntent.allCases.count == 3)
        #expect(ChatIntent.allCases.contains(.calm))
        #expect(ChatIntent.allCases.contains(.flirty))
        #expect(ChatIntent.allCases.contains(.direct))
    }

    // MARK: - Codable Tests

    @Test func chatIntentCodable() throws {
        let intent = ChatIntent.flirty

        let data = try JSONEncoder().encode(intent)
        let decoded = try JSONDecoder().decode(ChatIntent.self, from: data)

        #expect(decoded == .flirty)
    }

    @Test func chatIntentDecodingFromString() throws {
        let jsonString = "\"calm\""
        let data = jsonString.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ChatIntent.self, from: data)
        #expect(decoded == .calm)
    }
}
