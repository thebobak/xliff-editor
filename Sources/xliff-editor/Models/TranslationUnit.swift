import Foundation

/// Represents a single translation segment (`<trans-unit>`) in an XLIFF document.
public struct TranslationUnit: Identifiable, Equatable {
    /// The unique identifier of this translation unit (from the `id` attribute).
    public var id: String {
        return xmlElement.attribute(forName: "id")?.stringValue ?? UUID().uuidString
    }
    
    /// The source language text.
    public let source: String
    
    /// The target language text (translation).
    public var target: String
    
    /// Developer or translator note/comments.
    public var note: String
    
    /// The translation state (e.g. "needs-translation", "final", "needs-review-translation").
    public var state: String
    
    /// The raw XML element backing this unit.
    internal let xmlElement: XMLElement
    
    public init(xmlElement: XMLElement) {
        self.xmlElement = xmlElement
        
        // Extract Source
        if let sourceElement = xmlElement.elements(forName: "source").first {
            self.source = XMLTagTokenizer.tokenize(sourceElement)
        } else {
            self.source = ""
        }
        
        // Extract Target
        if let targetElement = xmlElement.elements(forName: "target").first {
            self.target = XMLTagTokenizer.tokenize(targetElement)
        } else {
            self.target = ""
        }
        
        // Extract Note
        self.note = xmlElement.elements(forName: "note").first?.stringValue ?? ""
        
        // Extract State
        if let targetElement = xmlElement.elements(forName: "target").first {
            self.state = targetElement.attribute(forName: "state")?.stringValue ?? ""
        } else {
            self.state = ""
        }
    }
    
    public static func == (lhs: TranslationUnit, rhs: TranslationUnit) -> Bool {
        return lhs.id == rhs.id &&
            lhs.source == rhs.source &&
            lhs.target == rhs.target &&
            lhs.note == rhs.note &&
            lhs.state == rhs.state
    }
}

/// Standard XLIFF translation unit states.
public enum XLIFFState: String, CaseIterable, Identifiable {
    case needsTranslation = "needs-translation"
    case needsReviewTranslation = "needs-review-translation"
    case final = "final"
    case signedOff = "signed-off"
    
    public var id: String { self.rawValue }
    
    public var displayName: String {
        switch self {
        case .needsTranslation: return "Needs Translation"
        case .needsReviewTranslation: return "Needs Review"
        case .final: return "Final"
        case .signedOff: return "Signed Off"
        }
    }
}
