import Foundation
import SwiftUI

/// Lightweight, main-thread-safe HTML to `AttributedString` and plain-text converter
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
        var boldDepth = 0
        var italicDepth = 0
        var underlineDepth = 0

        let scanner = Scanner(string: normalized)
        scanner.charactersToBeSkipped = nil

        while !scanner.isAtEnd {
            if let textChunk = scanner.scanUpToString("<"), !textChunk.isEmpty {
                let decoded = decodeEntities(textChunk)
                result.append(styledSegment(decoded, boldDepth: boldDepth, italicDepth: italicDepth, underlineDepth: underlineDepth))
            }

            if scanner.scanString("<") != nil {
                let tagContent = scanner.scanUpToString(">") ?? ""
                if scanner.scanString(">") == nil {
                    // Unclosed '<' (e.g., "Price < 500") is literal text, not an HTML tag.
                    result.append(styledSegment("<" + decodeEntities(tagContent), boldDepth: boldDepth, italicDepth: italicDepth, underlineDepth: underlineDepth))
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

        // Trim leading/trailing whitespace/newlines while preserving internal formatting.
        let plain = String(result.characters)
        let trimmed = plain.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return AttributedString("")
        }
        return result
    }

    private static func styledSegment(_ text: String, boldDepth: Int, italicDepth: Int, underlineDepth: Int) -> AttributedString {
        var segment = AttributedString(text)
        if boldDepth > 0 && italicDepth > 0 {
            segment.inlinePresentationIntent = [.stronglyEmphasized, .emphasized]
        } else if boldDepth > 0 {
            segment.inlinePresentationIntent = .stronglyEmphasized
        } else if italicDepth > 0 {
            segment.inlinePresentationIntent = .emphasized
        }
        if underlineDepth > 0 {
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
            .replacingOccurrences(of: "<ul[^>]*>|</ul>|<ol[^>]*>|</ol>", with: "\n", options: [.regularExpression, .caseInsensitive])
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
