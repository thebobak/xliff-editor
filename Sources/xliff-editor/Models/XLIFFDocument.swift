import Foundation

/// Manages the parsing, modification, and saving of an XLIFF 1.2 XML document.
public class XLIFFDocument {
    /// The parsed XML document.
    private let xmlDoc: XMLDocument
    
    /// The URL from which this document was loaded, if any.
    public let fileURL: URL?
    
    /// List of all translation units parsed from the XML.
    public private(set) var translationUnits: [TranslationUnit] = []
    
    /// The source language code (e.g. "en").
    public var sourceLanguage: String {
        guard let fileNode = (try? xmlDoc.nodes(forXPath: "//file"))?.first as? XMLElement else { return "" }
        return fileNode.attribute(forName: "source-language")?.stringValue ?? ""
    }
    
    /// The target language code (e.g. "fr").
    public var targetLanguage: String {
        guard let fileNode = (try? xmlDoc.nodes(forXPath: "//file"))?.first as? XMLElement else { return "" }
        return fileNode.attribute(forName: "target-language")?.stringValue ?? ""
    }
    
    /// Initializes an empty XLIFF Document (fallback/template).
    public init() {
        self.fileURL = nil
        let root = XMLElement(name: "xliff")
        root.addAttribute(XMLNode.attribute(withName: "version", stringValue: "1.2") as! XMLNode)
        root.addAttribute(XMLNode.attribute(withName: "xmlns", stringValue: "urn:oasis:names:tc:xliff:document:1.2") as! XMLNode)
        
        let file = XMLElement(name: "file")
        file.addAttribute(XMLNode.attribute(withName: "source-language", stringValue: "en") as! XMLNode)
        file.addAttribute(XMLNode.attribute(withName: "target-language", stringValue: "") as! XMLNode)
        file.addAttribute(XMLNode.attribute(withName: "datatype", stringValue: "plaintext") as! XMLNode)
        file.addAttribute(XMLNode.attribute(withName: "original", stringValue: "localizable.strings") as! XMLNode)
        
        let body = XMLElement(name: "body")
        file.addChild(body)
        root.addChild(file)
        
        self.xmlDoc = XMLDocument(rootElement: root)
        self.xmlDoc.characterEncoding = "utf-8"
        self.reloadUnits()
    }
    
    /// Initializes and parses an XLIFF Document from a file URL.
    public init(contentsOf url: URL) throws {
        self.fileURL = url
        // Load XML document options: preserve whitespace and structure
        let options = XMLNode.Options.nodePreserveAll
        self.xmlDoc = try XMLDocument(contentsOf: url, options: options)
        self.reloadUnits()
    }
    
    /// Reloads the translation units array from the current XML tree.
    private func reloadUnits() {
        do {
            let nodes = try xmlDoc.nodes(forXPath: "//trans-unit")
            self.translationUnits = nodes.compactMap { node -> TranslationUnit? in
                guard let element = node as? XMLElement else { return nil }
                return TranslationUnit(xmlElement: element)
            }
        } catch {
            print("Error query xpath: \(error)")
            self.translationUnits = []
        }
    }
    
    /// Updates the target translation text and status for a specific translation unit.
    /// - Parameters:
    ///   - unitId: The ID of the translation unit to update.
    ///   - newTarget: The new translation text.
    ///   - newState: The new translation state.
    public func updateUnit(id: String, target: String, state: String) {
        guard let unitIndex = translationUnits.firstIndex(where: { $0.id == id }) else { return }
        let element = translationUnits[unitIndex].xmlElement
        
        let sourceElement = element.elements(forName: "source").first
        let sourceTags = sourceElement != nil ? XMLTagTokenizer.extractTags(sourceElement!) : [:]
        let targetNodes = XMLTagTokenizer.detokenize(target, sourceTags: sourceTags)
        
        // Find or create the target element
        if let targetNode = element.elements(forName: "target").first {
            targetNode.setChildren(nil)
            for node in targetNodes {
                targetNode.addChild(node)
            }
            
            // Handle State Attribute
            if !state.isEmpty {
                if let stateAttr = targetNode.attribute(forName: "state") {
                    stateAttr.stringValue = state
                } else {
                    if let attr = XMLNode.attribute(withName: "state", stringValue: state) as? XMLNode {
                        targetNode.addAttribute(attr)
                    }
                }
            } else {
                targetNode.removeAttribute(forName: "state")
            }
        } else {
            // Target does not exist, let's create it
            let targetNode = XMLElement(name: "target")
            for node in targetNodes {
                targetNode.addChild(node)
            }
            
            if !state.isEmpty {
                if let attr = XMLNode.attribute(withName: "state", stringValue: state) as? XMLNode {
                    targetNode.addAttribute(attr)
                }
            }
            
            // Place <target> immediately after <source> if possible
            if let sourceNode = element.elements(forName: "source").first {
                let index = sourceNode.index
                element.insertChild(targetNode, at: index + 1)
            } else {
                element.addChild(targetNode)
            }
        }
        
        // Refresh local unit representation
        translationUnits[unitIndex] = TranslationUnit(xmlElement: element)
    }
    
    /// Updates the target language code for the file.
    public func setTargetLanguage(_ lang: String) {
        guard let fileNode = (try? xmlDoc.nodes(forXPath: "//file"))?.first as? XMLElement else { return }
        if let attr = fileNode.attribute(forName: "target-language") {
            attr.stringValue = lang
        } else {
            if let attr = XMLNode.attribute(withName: "target-language", stringValue: lang) as? XMLNode {
                fileNode.addAttribute(attr)
            }
        }
    }
    
    /// Returns the XML string representation of the document.
    public func xmlString() -> String {
        return xmlDoc.xmlString(options: .nodePrettyPrint)
    }
    
    /// Saves the document back to the specified URL or its original loading URL.
    public func write(to url: URL) throws {
        let xmlData = xmlDoc.xmlData(options: .nodePrettyPrint)
        try xmlData.write(to: url, options: .atomic)
    }
}
