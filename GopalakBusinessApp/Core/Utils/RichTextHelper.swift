import Foundation
import SwiftUI
import UIKit

/// Lightweight, main-thread-safe HTML <-> `AttributedString` / `NSAttributedString` and plain-text converter
/// supporting the basic tags emitted by Android's `RichTextHelper` (`<b>`, `<i>`, `<u>`,
/// `<br>`, `<p>`, `<ul>/<li>`, `<blockquote>`).
enum RichTextHelper {
    private static let entityMap: [(String, String)] = [
        ("&nbsp;", " "),
        ("&lt;", "<"),
        ("&gt;", ">"),
        ("&quot;", "\""),
        ("&#39;", "'"),
        ("&apos;", "'"),
        ("&amp;", "&")
    ]

    static func plainText(from html: String) -> String {
        let normalized = normalizeBlockTags(html)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        return decodeEntities(normalized)
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func attributedString(from html: String) -> AttributedString {
        let normalized = normalizeBlockTags(html).trimmingCharacters(in: .whitespacesAndNewlines)
        var result = AttributedString()

        parseInlineHTML(normalized) { text, isBold, isItalic, isUnderline in
            result.append(styledSegment(text, isBold: isBold, isItalic: isItalic, isUnderline: isUnderline))
        }

        let plain = String(result.characters)
        if plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return AttributedString("")
        }
        return result
    }

    static func nsAttributedString(
        from html: String,
        baseFont: UIFont = .systemFont(ofSize: 15),
        textColor: UIColor = UIColor(AppColors.textPrimary)
    ) -> NSAttributedString {
        let normalized = normalizeBlockTags(html).trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.isEmpty {
            return NSAttributedString()
        }

        let result = NSMutableAttributedString()
        parseInlineHTML(normalized) { text, isBold, isItalic, isUnderline in
            let font = fontWithTraits(baseFont: baseFont, isBold: isBold, isItalic: isItalic)
            var attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: textColor
            ]
            if isUnderline {
                attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue
            }
            result.append(NSAttributedString(string: text, attributes: attrs))
        }

        if result.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return NSAttributedString()
        }
        return result
    }

    static func html(from attributed: NSAttributedString) -> String {
        let fullText = attributed.string
        if fullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return ""
        }

        let rawLines = fullText.components(separatedBy: "\n")
        var lineStart = 0

        enum Block {
            case line(String)
            case list([String])
            case quote(String)
        }

        var blocks: [Block] = []
        var pendingListItems: [String] = []

        func flushList() {
            if !pendingListItems.isEmpty {
                blocks.append(.list(pendingListItems))
                pendingListItems.removeAll()
            }
        }

        for (index, line) in rawLines.enumerated() {
            let lineLength = (line as NSString).length
            let lineRange = NSRange(location: lineStart, length: lineLength)

            if line.hasPrefix("• ") {
                let contentRange = NSRange(location: lineRange.location + 2, length: max(0, lineRange.length - 2))
                pendingListItems.append(inlineHTML(from: attributed, in: contentRange))
            } else if line.hasPrefix("❝ ") {
                flushList()
                let contentStart = lineRange.location + 2
                var contentLength = max(0, lineRange.length - 2)
                if line.hasSuffix(" ❞") && contentLength >= 2 {
                    contentLength -= 2
                }
                let contentRange = NSRange(location: contentStart, length: contentLength)
                blocks.append(.quote(inlineHTML(from: attributed, in: contentRange)))
            } else {
                flushList()
                blocks.append(.line(inlineHTML(from: attributed, in: lineRange)))
            }

            // Advance past the line + "\n" (if not the last element)
            lineStart += lineLength + (index < rawLines.count - 1 ? 1 : 0)
        }
        flushList()

        var htmlOutput = ""
        for (idx, block) in blocks.enumerated() {
            switch block {
            case .line(let content):
                if idx > 0, case .line = blocks[idx - 1] {
                    htmlOutput += "<br>"
                } else if idx > 0, content.isEmpty {
                    htmlOutput += "<br>"
                }
                htmlOutput += content
            case .list(let items):
                htmlOutput += "<ul>" + items.map { "<li>\($0)</li>" }.joined() + "</ul>"
            case .quote(let content):
                htmlOutput += "<blockquote>\(content)</blockquote>"
            }
        }

        return htmlOutput
    }

    static func fontWithTraits(baseFont: UIFont, isBold: Bool, isItalic: Bool) -> UIFont {
        var traits: UIFontDescriptor.SymbolicTraits = []
        if isBold { traits.insert(.traitBold) }
        if isItalic { traits.insert(.traitItalic) }
        if let descriptor = baseFont.fontDescriptor.withSymbolicTraits(traits) {
            return UIFont(descriptor: descriptor, size: baseFont.pointSize)
        }
        if isBold && !isItalic {
            return .boldSystemFont(ofSize: baseFont.pointSize)
        }
        if isItalic && !isBold {
            return .italicSystemFont(ofSize: baseFont.pointSize)
        }
        return baseFont
    }

    private static func parseInlineHTML(
        _ normalized: String,
        onSegment: (_ text: String, _ isBold: Bool, _ isItalic: Bool, _ isUnderline: Bool) -> Void
    ) {
        var boldDepth = 0
        var italicDepth = 0
        var underlineDepth = 0

        let scanner = Scanner(string: normalized)
        scanner.charactersToBeSkipped = nil

        while !scanner.isAtEnd {
            if let textChunk = scanner.scanUpToString("<"), !textChunk.isEmpty {
                let decoded = decodeEntities(textChunk)
                onSegment(decoded, boldDepth > 0, italicDepth > 0, underlineDepth > 0)
            }

            if scanner.scanString("<") != nil {
                let tagContent = scanner.scanUpToString(">") ?? ""
                if scanner.scanString(">") == nil {
                    onSegment("<" + decodeEntities(tagContent), boldDepth > 0, italicDepth > 0, underlineDepth > 0)
                    continue
                }
                let tag = tagContent
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .lowercased()
                    .split(separator: " ")
                    .first
                    .map(String.init) ?? ""

                switch tag {
                case "b", "strong":
                    boldDepth += 1
                case "/b", "/strong":
                    boldDepth = max(0, boldDepth - 1)
                case "i", "em":
                    italicDepth += 1
                case "/i", "/em":
                    italicDepth = max(0, italicDepth - 1)
                case "u":
                    underlineDepth += 1
                case "/u":
                    underlineDepth = max(0, underlineDepth - 1)
                default:
                    break
                }
            }
        }
    }

    private static func inlineHTML(from attributed: NSAttributedString, in range: NSRange) -> String {
        guard range.length > 0 else { return "" }
        let nsText = attributed.string as NSString

        struct Run {
            var text: String
            let isBold: Bool
            let isItalic: Bool
            let isUnderline: Bool
        }

        var runs: [Run] = []
        attributed.enumerateAttributes(in: range, options: []) { attrs, subRange, _ in
            let chunk = nsText.substring(with: subRange)
            guard !chunk.isEmpty else { return }

            let font = attrs[.font] as? UIFont
            let traits = font?.fontDescriptor.symbolicTraits ?? []
            let isBold = traits.contains(.traitBold)
            let isItalic = traits.contains(.traitItalic)
            let underlineValue = (attrs[.underlineStyle] as? Int) ?? 0
            let isUnderline = underlineValue != 0

            if let last = runs.last,
               last.isBold == isBold,
               last.isItalic == isItalic,
               last.isUnderline == isUnderline {
                runs[runs.count - 1].text += chunk
            } else {
                runs.append(Run(text: chunk, isBold: isBold, isItalic: isItalic, isUnderline: isUnderline))
            }
        }

        return runs.map { run in
            var escaped = escapeHTML(run.text)
            if run.isUnderline { escaped = "<u>\(escaped)</u>" }
            if run.isItalic { escaped = "<i>\(escaped)</i>" }
            if run.isBold { escaped = "<b>\(escaped)</b>" }
            return escaped
        }.joined()
    }

    private static func escapeHTML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func styledSegment(_ text: String, isBold: Bool, isItalic: Bool, isUnderline: Bool) -> AttributedString {
        var segment = AttributedString(text)
        if isBold && isItalic {
            segment.inlinePresentationIntent = [.stronglyEmphasized, .emphasized]
        } else if isBold {
            segment.inlinePresentationIntent = .stronglyEmphasized
        } else if isItalic {
            segment.inlinePresentationIntent = .emphasized
        }
        if isUnderline {
            segment.underlineStyle = .single
        }
        return segment
    }

    private static func normalizeBlockTags(_ html: String) -> String {
        html
            .replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "</p>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<p[^>]*>", with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "<li[^>]*>", with: "\n• ", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "</li>", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "<ul[^>]*>|<ol[^>]*>", with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "</ul>|</ol>", with: "\n", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "<blockquote[^>]*>", with: "\n❝ ", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "</blockquote>", with: " ❞\n", options: .caseInsensitive)
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
    }

    private static func decodeEntities(_ text: String) -> String {
        var output = text
        for (entity, replacement) in entityMap {
            output = output.replacingOccurrences(of: entity, with: replacement)
        }
        return output
    }
}
