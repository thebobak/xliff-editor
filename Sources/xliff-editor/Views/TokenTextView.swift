import SwiftUI
import AppKit

extension NSAttributedString.Key {
    /// Custom attribute key used to mark XML tag tokens for layout background rendering.
    static let tagTokenColor = NSAttributedString.Key("XLIFFTagTokenColor")
}

/// A custom NSTextView wrapper that styles `{g:ID}`, `{/g:ID}`, and `{x:ID}` tokens as un-editable,
/// styled badges with custom pill rendering or plain text colors based on user preferences.
struct TokenTextView: NSViewRepresentable {
    @Binding var text: String
    var isEditable: Bool = true
    var tagStyle: XLIFFEditorViewModel.TagStyle = .pill
    var tagColor: XLIFFEditorViewModel.TagColor = .blue
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autoresizingMask = [.width, .height]
        scrollView.drawsBackground = false
        
        let contentSize = scrollView.contentSize
        
        // Create custom layout manager that draws capsule pill shapes
        let layoutManager = TokenLayoutManager()
        layoutManager.tagStyle = tagStyle
        
        let textStorage = NSTextStorage()
        textStorage.addLayoutManager(layoutManager)
        
        let containerSize = NSSize(width: contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        let textContainer = NSTextContainer(size: containerSize)
        textContainer.widthTracksTextView = true
        layoutManager.addTextContainer(textContainer)
        
        let textView = NSTextView(frame: NSRect(origin: .zero, size: contentSize), textContainer: textContainer)
        textView.autoresizingMask = .width
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.delegate = context.coordinator
        textView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isRichText = false
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.isEditable = isEditable
        textView.isSelectable = true
        
        // Allow undo/redo
        textView.allowsUndo = isEditable
        
        scrollView.documentView = textView
        return scrollView
    }
    
    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView,
              let layoutManager = textView.layoutManager as? TokenLayoutManager else { return }
        
        layoutManager.tagStyle = tagStyle
        context.coordinator.tagStyle = tagStyle
        context.coordinator.tagColor = tagColor
        
        // Update text content only when changed externally
        if textView.string != text {
            textView.string = text
        }
        context.coordinator.applyTokenStyling(textView)
        
        // Force redraw text container background when settings change
        textView.needsDisplay = true
    }
    
    @MainActor
    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: TokenTextView
        var isApplyingStyling = false
        var tagStyle: XLIFFEditorViewModel.TagStyle = .pill
        var tagColor: XLIFFEditorViewModel.TagColor = .blue
        
        init(_ parent: TokenTextView) {
            self.parent = parent
        }
        
        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            
            // Prevent recursive update calls
            if isApplyingStyling { return }
            
            let newText = textView.string
            if parent.text != newText {
                parent.text = newText
            }
            
            applyTokenStyling(textView)
        }
        
        func applyTokenStyling(_ textView: NSTextView) {
            guard !isApplyingStyling else { return }
            isApplyingStyling = true
            
            let textStorage = textView.textStorage
            let wholeRange = NSRange(location: 0, length: textStorage?.length ?? 0)
            
            // Reset existing styling to default text values
            textStorage?.removeAttribute(.tagTokenColor, range: wholeRange)
            textStorage?.removeAttribute(.backgroundColor, range: wholeRange)
            textStorage?.removeAttribute(.foregroundColor, range: wholeRange)
            textStorage?.removeAttribute(.font, range: wholeRange)
            textStorage?.removeAttribute(.kern, range: wholeRange)
            textStorage?.removeAttribute(.paragraphStyle, range: wholeRange)
            
            let defaultFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
            textStorage?.addAttribute(.font, value: defaultFont, range: wholeRange)
            textStorage?.addAttribute(.foregroundColor, value: NSColor.textColor, range: wholeRange)
            
            // Add custom paragraph style with line spacing and line height to prevent vertical overlaps/clipping
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.lineSpacing = 4.0
            if tagStyle == .pill {
                paragraphStyle.minimumLineHeight = 22.0
                paragraphStyle.maximumLineHeight = 22.0
            }
            textStorage?.addAttribute(.paragraphStyle, value: paragraphStyle, range: wholeRange)
            
            let text = textView.string
            let tokenRanges = XMLTagTokenizer.findTokenRanges(in: text)
            
            // Apply distinct styling to matching tokens
            for range in tokenRanges {
                let color = tagColor.nsColor
                
                // Add the custom color attribute so the custom layout manager can draw the pill shape
                textStorage?.addAttribute(.tagTokenColor, value: color, range: range)
                
                // Foreground color for text inside/of token
                textStorage?.addAttribute(.foregroundColor, value: color, range: range)
                
                // Bold font style for tokens
                let boldFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .bold)
                textStorage?.addAttribute(.font, value: boldFont, range: range)
                
                // Add horizontal kerning spacer margins to prevent text overlapping the expanded pill background
                if tagStyle == .pill {
                    // Spacing after token (last character of the token pushes subsequent text right)
                    if range.length > 0 {
                        let lastCharRange = NSRange(location: range.location + range.length - 1, length: 1)
                        textStorage?.addAttribute(.kern, value: 2.0 as NSNumber, range: lastCharRange)
                    }
                    
                    // Spacing before token (character preceding the token pushes the token right)
                    if range.location > 0 {
                        let prevCharRange = NSRange(location: range.location - 1, length: 1)
                        textStorage?.addAttribute(.kern, value: 2.0 as NSNumber, range: prevCharRange)
                    }
                }
            }
            
            isApplyingStyling = false
        }
        
        func textView(_ textView: NSTextView, shouldChangeTextIn affectedCharRange: NSRange, replacementString: String?) -> Bool {
            let text = textView.string
            let tokenRanges = XMLTagTokenizer.findTokenRanges(in: text)
            
            for range in tokenRanges {
                // If selection/cursor matches exactly a token range (e.g. deleting the token), allow it
                if affectedCharRange == range {
                    return true
                }
                
                // Cursor insertion (zero-length edit)
                if affectedCharRange.length == 0 {
                    let location = affectedCharRange.location
                    if location > range.location && location < range.location + range.length {
                        return false // block typing strictly inside the token
                    }
                } else {
                    // Selection replacement/deletion (non-zero length edit)
                    let intersection = NSIntersectionRange(affectedCharRange, range)
                    if intersection.length > 0 {
                        // Check if the edit fully encloses the token
                        let encloses = affectedCharRange.location <= range.location &&
                            (range.location + range.length) <= (affectedCharRange.location + affectedCharRange.length)
                        if encloses {
                            continue
                        }
                        return false // block editing that partially overlaps or edits the token
                    }
                }
            }
            return true
        }
    }
}

/// Custom NSLayoutManager that draws nice rounded capsule (pill) backgrounds with padding
/// for XLIFF tag tokens while preserving default text rendering.
class TokenLayoutManager: NSLayoutManager {
    var tagStyle: XLIFFEditorViewModel.TagStyle = .pill
    
    override func drawBackground(forGlyphRange glyphsToShow: NSRange, at origin: CGPoint) {
        guard tagStyle == .pill, let textStorage = self.textStorage else {
            super.drawBackground(forGlyphRange: glyphsToShow, at: origin)
            return
        }
        
        let charRange = self.characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
        
        // Find ranges with custom token color attribute
        textStorage.enumerateAttribute(.tagTokenColor, in: charRange, options: []) { value, range, stop in
            guard let color = value as? NSColor else { return }
            
            let glyphRange = self.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            guard let textContainer = self.textContainers.first else { return }
            
            self.enumerateEnclosingRects(forGlyphRange: glyphRange, withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0), in: textContainer) { rect, rectStop in
                var adjustedRect = rect
                adjustedRect.origin.x += origin.x
                adjustedRect.origin.y += origin.y
                
                // Add horizontal and vertical padding for pill shape
                let hPadding: CGFloat = 3.0
                let vPadding: CGFloat = 1.5
                let verticalOffset: CGFloat = 1.0
                
                adjustedRect.origin.x -= hPadding
                adjustedRect.size.width += hPadding * 2
                adjustedRect.origin.y -= vPadding
                adjustedRect.origin.y += verticalOffset
                adjustedRect.size.height += vPadding * 2
                
                // Draw rounded pill background
                let path = NSBezierPath(roundedRect: adjustedRect, xRadius: adjustedRect.size.height / 2, yRadius: adjustedRect.size.height / 2)
                color.withAlphaComponent(0.12).setFill()
                path.fill()
                
                // Draw a subtle border stroke around the pill
                color.withAlphaComponent(0.3).setStroke()
                path.lineWidth = 1.0
                path.stroke()
            }
        }
    }
}
