//
//  SavedSuggestion.swift
//  Bond
//
//  Model for saved/favorited AI suggestions
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class SavedSuggestion {
    // MARK: - Properties
    // CloudKit requires default values for all non-optional properties
    var id: UUID = UUID()
    var text: String = ""
    var categoryRaw: String = SuggestionCategory.text.rawValue  // Store as string for SwiftData compatibility
    var savedAt: Date = Date()

    // Optional context
    var personName: String?
    var note: String?

    // MARK: - Computed
    var category: SuggestionCategory {
        get { SuggestionCategory(rawValue: categoryRaw) ?? .text }
        set { categoryRaw = newValue.rawValue }
    }

    // MARK: - Initialization
    init(
        text: String,
        category: SuggestionCategory,
        personName: String? = nil,
        note: String? = nil
    ) {
        self.id = UUID()
        self.text = text
        self.categoryRaw = category.rawValue
        self.personName = personName
        self.note = note
        self.savedAt = Date()
    }
}
