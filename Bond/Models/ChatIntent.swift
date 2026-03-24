//
//  ChatIntent.swift
//  Bond
//
//  Enum for chat reply intent types
//

import Foundation
import SwiftUI

enum ChatIntent: String, CaseIterable, Codable {
    case calm = "calm"
    case flirty = "flirty"
    case direct = "direct"

    var displayName: String {
        switch self {
        case .calm: return "Calm"
        case .flirty: return "Flirty"
        case .direct: return "Direct"
        }
    }

    var icon: String {
        switch self {
        case .calm: return "leaf.fill"
        case .flirty: return "heart.fill"
        case .direct: return "bolt.fill"
        }
    }

    var color: Color {
        switch self {
        case .calm: return .bondAccentTeal
        case .flirty: return .bondAccentCoral
        case .direct: return .bondAccentPurple
        }
    }

    var description: String {
        switch self {
        case .calm: return "Relaxed and thoughtful"
        case .flirty: return "Playful and charming"
        case .direct: return "Clear and confident"
        }
    }
}
