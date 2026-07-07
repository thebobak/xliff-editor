import Foundation

/// Utility to tokenize XLIFF inline tags (<g> and <x>) to user-friendly strings like `{g:1}text{/g:1}` and `{x:logo}`,
/// and parse them back to XML structures preserving all original attributes.
public struct XMLTagTokenizer {
    
    /// Converts an XMLElement's child structure to a tokenized string representation.
    /// - Parameter element: The XMLElement to tokenize (e.g. `<source>` or `<target>`).
    /// - Returns: A simplified tokenized string.
    public static func tokenize(_ element: XMLElement) -> String {
        guard let children = element.children, !children.isEmpty else {
            return element.stringValue ?? ""
        }
        
        var result = ""
        for child in children {
            if child.kind == .text {
                result.append(child.stringValue ?? "")
            } else if let childElement = child as? XMLElement {
                let name = childElement.name ?? ""
                let tagId = childElement.attribute(forName: "id")?.stringValue ?? "unknown"
                
                if name == "g" {
                    result.append("{g:\(tagId)}")
                    result.append(tokenize(childElement))
                    result.append("{/g:\(tagId)}")
                } else if name == "x" {
                    result.append("{x:\(tagId)}")
                } else {
                    // Fallback for unrecognized tags: preserve as XML representation
                    result.append(childElement.xmlString)
                }
            } else {
                result.append(child.xmlString)
            }
        }
        return result
    }
    
    /// Extracts all original formatting and placeholder tags recursively from an element.
    /// - Parameter element: The element containing original tags (typically `<source>`).
    /// - Returns: A dictionary of tags keyed by type and ID (e.g. `"g:1"`, `"x:logo"`).
    public static func extractTags(_ element: XMLElement) -> [String: XMLElement] {
        var tags: [String: XMLElement] = [:]
        
        func traverse(_ node: XMLNode) {
            guard let elem = node as? XMLElement else { return }
            let name = elem.name ?? ""
            let tagId = elem.attribute(forName: "id")?.stringValue
            
            if let id = tagId {
                if name == "g" {
                    tags["g:\(id)"] = elem
                } else if name == "x" {
                    tags["x:\(id)"] = elem
                }
            }
            
            if let children = elem.children {
                for child in children {
                    traverse(child)
                }
            }
        }
        
        traverse(element)
        return tags
    }
    
    private struct ParsedTagFrame {
        let tagId: String
        let originalElement: XMLElement?
        var children: [XMLNode] = []
    }
    
    /// Parses a tokenized string and returns corresponding XML nodes.
    /// - Parameters:
    ///   - text: The tokenized string to parse.
    ///   - sourceTags: A dictionary of original tags to preserve attributes (e.g., from `extractTags`).
    /// - Returns: An array of XMLNode structure.
    public static func detokenize(_ text: String, sourceTags: [String: XMLElement]) -> [XMLNode] {
        var stack: [ParsedTagFrame] = []
        var rootNodes: [XMLNode] = []
        
        var currentText = ""
        var index = text.startIndex
        
        func flushText() {
            if !currentText.isEmpty {
                let textNode = XMLNode.text(withStringValue: currentText) as! XMLNode
                if !stack.isEmpty {
                    stack[stack.count - 1].children.append(textNode)
                } else {
                    rootNodes.append(textNode)
                }
                currentText = ""
            }
        }
        
        while index < text.endIndex {
            if text[index] == "{" {
                let remaining = text[index...]
                if let closingBraceOffset = remaining.firstIndex(of: "}") {
                    let token = String(remaining[remaining.startIndex...closingBraceOffset])
                    let tokenContent = String(token.dropFirst().dropLast()) // remove { and }
                    
                    if tokenContent.hasPrefix("g:") {
                        let tagId = String(tokenContent.dropFirst(2))
                        flushText()
                        let originalElement = sourceTags["g:\(tagId)"]
                        stack.append(ParsedTagFrame(tagId: tagId, originalElement: originalElement))
                        index = text.index(index, offsetBy: token.count)
                        continue
                    } else if tokenContent.hasPrefix("/g:") {
                        let tagId = String(tokenContent.dropFirst(3))
                        flushText()
                        
                        // Find matching stack frame (resilient to mismatched closing tags)
                        if let frameIndex = stack.lastIndex(where: { $0.tagId == tagId }) {
                            // Pop all frames up to and including the matching one
                            while stack.count > frameIndex {
                                guard let finishedFrame = stack.popLast() else { break }
                                
                                let element: XMLElement
                                if let orig = finishedFrame.originalElement {
                                    element = orig.copy() as! XMLElement
                                    element.setChildren(nil)
                                } else {
                                    element = XMLElement(name: "g")
                                    element.addAttribute(XMLNode.attribute(withName: "id", stringValue: finishedFrame.tagId) as! XMLNode)
                                }
                                
                                for child in finishedFrame.children {
                                    element.addChild(child)
                                }
                                
                                if !stack.isEmpty {
                                    stack[stack.count - 1].children.append(element)
                                } else {
                                    rootNodes.append(element)
                                }
                            }
                        }
                        
                        index = text.index(index, offsetBy: token.count)
                        continue
                    } else if tokenContent.hasPrefix("x:") {
                        let tagId = String(tokenContent.dropFirst(2))
                        flushText()
                        
                        let element: XMLElement
                        if let orig = sourceTags["x:\(tagId)"] {
                            element = orig.copy() as! XMLElement
                        } else {
                            element = XMLElement(name: "x")
                            element.addAttribute(XMLNode.attribute(withName: "id", stringValue: tagId) as! XMLNode)
                        }
                        
                        if !stack.isEmpty {
                            stack[stack.count - 1].children.append(element)
                        } else {
                            rootNodes.append(element)
                        }
                        
                        index = text.index(index, offsetBy: token.count)
                        continue
                    }
                }
            }
            
            currentText.append(text[index])
            index = text.index(after: index)
        }
        
        flushText()
        
        // Handle any unclosed tags at the end of text
        while let unfinishedFrame = stack.popLast() {
            let element: XMLElement
            if let orig = unfinishedFrame.originalElement {
                element = orig.copy() as! XMLElement
                element.setChildren(nil)
            } else {
                element = XMLElement(name: "g")
                element.addAttribute(XMLNode.attribute(withName: "id", stringValue: unfinishedFrame.tagId) as! XMLNode)
            }
            for child in unfinishedFrame.children {
                element.addChild(child)
            }
            if !stack.isEmpty {
                stack[stack.count - 1].children.append(element)
            } else {
                rootNodes.append(element)
            }
        }
        
        return rootNodes
    }
    
    /// Finds all token ranges within a string.
    public static func findTokenRanges(in text: String) -> [NSRange] {
        let pattern = "\\{g:[^}]+\\}|\\{\\/g:[^}]+\\}|\\{x:[^}]+\\}"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return []
        }
        let nsString = text as NSString
        let results = regex.matches(in: text, options: [], range: NSRange(location: 0, length: nsString.length))
        return results.map { $0.range }
    }
}
