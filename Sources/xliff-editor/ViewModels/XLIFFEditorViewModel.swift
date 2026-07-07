import Foundation
import Combine
import AppKit
import SwiftUI

/// Filter categories for the translation units.
public enum StatusFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case untranslated = "Untranslated"
    case translated = "Translated"
    case needsReview = "Needs Review"
    
    public var id: String { self.rawValue }
}

/// The ViewModel managing the application state, filters, search, and document interactions.
public class XLIFFEditorViewModel: ObservableObject {
    /// The currently open XLIFF document.
    @Published var document: XLIFFDocument? = nil
    
    /// Unfiltered, raw translation units from the document.
    @Published var units: [TranslationUnit] = []
    
    /// The ID of the currently selected translation unit.
    @Published var selectedUnitId: String? = nil
    
    /// The search query for filtering units.
    @Published var searchQuery: String = ""
    
    /// The active status filter.
    @Published var statusFilter: StatusFilter = .all
    
    /// The target language string.
    @Published var targetLanguageInput: String = ""
    
    /// Indicates whether the document has unsaved modifications.
    @Published var hasUnsavedChanges: Bool = false
    
    /// Total count of translation units.
    @Published var totalCount: Int = 0
    
    /// Count of translated units.
    @Published var translatedCount: Int = 0
    
    /// Count of untranslated units.
    @Published var untranslatedCount: Int = 0
    
    /// Count of units that need review.
    @Published var needsReviewCount: Int = 0
    
    /// User preference for tag style (pill vs text)
    @Published var tagStyle: TagStyle = TagStyle(rawValue: UserDefaults.standard.string(forKey: "tagStyle") ?? "") ?? .pill {
        didSet {
            UserDefaults.standard.set(tagStyle.rawValue, forKey: "tagStyle")
        }
    }
    
    /// User preference for tag color
    @Published var tagColor: TagColor = TagColor(rawValue: UserDefaults.standard.string(forKey: "tagColor") ?? "") ?? .blue {
        didSet {
            UserDefaults.standard.set(tagColor.rawValue, forKey: "tagColor")
        }
    }
    
    public init() {}
    
    /// Computes the list of units matching search and status criteria.
    public var filteredUnits: [TranslationUnit] {
        return units.filter { unit in
            // Filter by Status
            let matchesStatus: Bool
            switch statusFilter {
            case .all:
                matchesStatus = true
            case .untranslated:
                matchesStatus = unit.target.isEmpty
            case .translated:
                // Consider translated if target is populated and it's not marked for review
                matchesStatus = !unit.target.isEmpty && unit.state != XLIFFState.needsReviewTranslation.rawValue
            case .needsReview:
                matchesStatus = unit.state == XLIFFState.needsReviewTranslation.rawValue
            }
            
            guard matchesStatus else { return false }
            
            // Filter by Search Query
            if searchQuery.isEmpty { return true }
            return unit.id.localizedCaseInsensitiveContains(searchQuery) ||
                   unit.source.localizedCaseInsensitiveContains(searchQuery) ||
                   unit.target.localizedCaseInsensitiveContains(searchQuery) ||
                   unit.note.localizedCaseInsensitiveContains(searchQuery)
        }
    }
    
    /// Loads an XLIFF file from a URL.
    public func loadFile(from url: URL) {
        do {
            let doc = try XLIFFDocument(contentsOf: url)
            self.document = doc
            self.units = doc.translationUnits
            self.targetLanguageInput = doc.targetLanguage
            self.selectedUnitId = doc.translationUnits.first?.id
            self.hasUnsavedChanges = false
            self.updateStatistics()
        } catch {
            print("Error loading file: \(error)")
        }
    }
    
    /// Creates a new empty XLIFF document.
    public func createNewDocument() {
        let doc = XLIFFDocument()
        self.document = doc
        self.units = doc.translationUnits
        self.targetLanguageInput = doc.targetLanguage
        self.selectedUnitId = nil
        self.hasUnsavedChanges = false
        self.updateStatistics()
    }
    
    /// Saves the current document to its original location.
    public func saveDocument() {
        guard let doc = document, let url = doc.fileURL else { return }
        do {
            doc.setTargetLanguage(targetLanguageInput)
            try doc.write(to: url)
            self.hasUnsavedChanges = false
            print("Document saved successfully to \(url.path)")
        } catch {
            print("Error saving document: \(error)")
        }
    }
    
    /// Saves the current document to a new location.
    public func saveDocument(to url: URL) {
        guard let doc = document else { return }
        do {
            doc.setTargetLanguage(targetLanguageInput)
            try doc.write(to: url)
            // Re-load the document with the new URL
            self.document = try XLIFFDocument(contentsOf: url)
            self.hasUnsavedChanges = false
            self.updateStatistics()
            print("Document saved successfully to \(url.path)")
        } catch {
            print("Error saving document to \(url.path): \(error)")
        }
    }
    
    /// Updates the target text and state of a translation unit.
    public func updateUnit(id: String, target: String, state: String) {
        guard let doc = document else { return }
        doc.updateUnit(id: id, target: target, state: state)
        self.units = doc.translationUnits
        self.hasUnsavedChanges = true
        self.updateStatistics()
    }
    
    /// Updates target language.
    public func updateTargetLanguage(_ newLang: String) {
        self.targetLanguageInput = newLang
        self.hasUnsavedChanges = true
    }
    
    /// Helper to update the live stats.
    private func updateStatistics() {
        totalCount = units.count
        translatedCount = units.filter { !$0.target.isEmpty && $0.state != XLIFFState.needsReviewTranslation.rawValue }.count
        untranslatedCount = units.filter { $0.target.isEmpty }.count
        needsReviewCount = units.filter { $0.state == XLIFFState.needsReviewTranslation.rawValue }.count
    }
}

extension XLIFFEditorViewModel {
    /// User preference for tag style (pill vs text)
    public enum TagStyle: String, CaseIterable, Identifiable {
        case pill = "Pills"
        case text = "Text"
        public var id: String { self.rawValue }
    }
    
    /// User preference for tag color
    public enum TagColor: String, CaseIterable, Identifiable {
        case blue = "Blue"
        case purple = "Purple"
        case green = "Green"
        case orange = "Orange"
        
        public var id: String { self.rawValue }
        
        public var nsColor: NSColor {
            switch self {
            case .blue: return .systemBlue
            case .purple: return .systemPurple
            case .green: return .systemGreen
            case .orange: return .systemOrange
            }
        }
        
        public var color: Color {
            switch self {
            case .blue: return .blue
            case .purple: return .purple
            case .green: return .green
            case .orange: return .orange
            }
        }
    }
}
