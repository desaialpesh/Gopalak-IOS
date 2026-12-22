import Combine
import SwiftUI
import UIKit

/// Reusable WYSIWYG rich-text editor backed by `UITextView` that displays live formatted text
/// (no visible HTML tags) while binding transparently to clean HTML (`<b>`, `<i>`, `<u>`, `<br>`, `<ul>/<li>`, `<blockquote>`).
struct RichTextEditorView: View {
    @Binding var text: String
    let placeholder: String
    var minHeight: CGFloat = 130

    @StateObject private var controller = RichTextEditorController()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            toolbar
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(AppColors.purpleContainer.opacity(0.35))

            Divider()
                .overlay(AppColors.inputBorder)

            ZStack(alignment: .topLeading) {
                WYSIWYGTextView(
                    htmlText: $text,
                    controller: controller
                )
                .frame(minHeight: minHeight, maxHeight: minHeight + 90)

                if controller.isEmpty {
                    Text(placeholder)
                        .font(AppTypography.bodyInput)
                        .foregroundStyle(AppColors.textMuted)
                        .padding(.top, 12)
                        .padding(.leading, 13)
                        .allowsHitTesting(false)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.inputBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.inputBorder, lineWidth: 1)
        )
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            formatButton(systemName: "bold", label: "Bold", isActive: controller.isBold) {
                controller.toggleBold()
            }
            formatButton(systemName: "italic", label: "Italic", isActive: controller.isItalic) {
                controller.toggleItalic()
            }
            formatButton(systemName: "underline", label: "Underline", isActive: controller.isUnderline) {
                controller.toggleUnderline()
            }
            formatButton(systemName: "list.bullet", label: "Bullet List", isActive: controller.isBullet) {
                controller.toggleBullet()
            }
            formatButton(systemName: "text.quote", label: "Quote", isActive: controller.isQuote) {
                controller.toggleQuote()
            }

            Spacer()
        }
    }

    private func formatButton(
        systemName: String,
        label: String,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isActive ? .white : AppColors.textPrimary)
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isActive ? AppColors.brandPrimary : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(isActive ? AppColors.brandPrimary : AppColors.inputBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - UITextView Wrapper & Controller

private final class RichTextEditorController: ObservableObject {
    @Published var isBold = false
    @Published var isItalic = false
    @Published var isUnderline = false
    @Published var isBullet = false
    @Published var isQuote = false
    @Published var isEmpty = true

    weak var textView: UITextView?
    var lastSyncedHTML: String = ""
    var onHTMLChange: ((String) -> Void)?

    let baseFont = UIFont.systemFont(ofSize: 15)
    let textColor = UIColor(AppColors.textPrimary)

    func refreshState() {
        guard let textView else { return }
        isEmpty = textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        let selectedRange = textView.selectedRange
        let attrs: [NSAttributedString.Key: Any]
        if selectedRange.length > 0, selectedRange.location < textView.attributedText.length {
            attrs = textView.attributedText.attributes(at: selectedRange.location, effectiveRange: nil)
        } else if textView.attributedText.length > 0, selectedRange.location > 0 {
            attrs = textView.typingAttributes
        } else {
            attrs = textView.typingAttributes
        }

        let font = (attrs[.font] as? UIFont) ?? baseFont
        let traits = font.fontDescriptor.symbolicTraits
        isBold = traits.contains(.traitBold)
        isItalic = traits.contains(.traitItalic)
        isUnderline = ((attrs[.underlineStyle] as? Int) ?? 0) != 0

        let nsText = textView.text as NSString
        let safeLoc = min(selectedRange.location, nsText.length)
        let lineRange = nsText.lineRange(for: NSRange(location: safeLoc, length: 0))
        let lineText = nsText.substring(with: lineRange)
        isBullet = lineText.hasPrefix("• ")
        isQuote = lineText.hasPrefix("❝ ")
    }

    func syncHTML() {
        guard let textView else { return }
        let html = RichTextHelper.html(from: textView.attributedText)
        lastSyncedHTML = html
        onHTMLChange?(html)
        refreshState()
    }

    func toggleBold() {
        toggleFontTrait(.traitBold)
    }

    func toggleItalic() {
        toggleFontTrait(.traitItalic)
    }

    func toggleUnderline() {
        guard let textView else { return }
        let range = textView.selectedRange

        if range.length > 0 {
            let shouldRemove = selectionHasUnderline(in: textView.attributedText, range: range)
            textView.textStorage.beginEditing()
            if shouldRemove {
                textView.textStorage.removeAttribute(.underlineStyle, range: range)
            } else {
                textView.textStorage.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range)
            }
            textView.textStorage.endEditing()
            textView.selectedRange = range
            syncHTML()
        } else {
            var typing = defaultTypingAttributes(from: textView.typingAttributes)
            let current = ((typing[.underlineStyle] as? Int) ?? 0) != 0
            if current {
                typing.removeValue(forKey: .underlineStyle)
            } else {
                typing[.underlineStyle] = NSUnderlineStyle.single.rawValue
            }
            textView.typingAttributes = typing
            refreshState()
        }
    }

    func toggleBullet() {
        toggleLinePrefix("• ", alternatePrefix: "❝ ")
    }

    func toggleQuote() {
        toggleLinePrefix("❝ ", alternatePrefix: "• ")
    }

    private func toggleFontTrait(_ trait: UIFontDescriptor.SymbolicTraits) {
        guard let textView else { return }
        let range = textView.selectedRange

        if range.length > 0 {
            let allHaveTrait = selectionHasTrait(trait, in: textView.attributedText, range: range)
            textView.textStorage.beginEditing()
            textView.textStorage.enumerateAttribute(.font, in: range, options: []) { value, subRange, _ in
                let currentFont = (value as? UIFont) ?? baseFont
                var traits = currentFont.fontDescriptor.symbolicTraits
                if allHaveTrait {
                    traits.remove(trait)
                } else {
                    traits.insert(trait)
                }
                let updatedFont = RichTextHelper.fontWithTraits(
                    baseFont: baseFont,
                    isBold: traits.contains(.traitBold),
                    isItalic: traits.contains(.traitItalic)
                )
                textView.textStorage.addAttribute(.font, value: updatedFont, range: subRange)
            }
            textView.textStorage.endEditing()
            textView.selectedRange = range
            syncHTML()
        } else {
            var typing = defaultTypingAttributes(from: textView.typingAttributes)
            let currentFont = (typing[.font] as? UIFont) ?? baseFont
            var traits = currentFont.fontDescriptor.symbolicTraits
            if traits.contains(trait) {
                traits.remove(trait)
            } else {
                traits.insert(trait)
            }
            typing[.font] = RichTextHelper.fontWithTraits(
                baseFont: baseFont,
                isBold: traits.contains(.traitBold),
                isItalic: traits.contains(.traitItalic)
            )
            textView.typingAttributes = typing
            refreshState()
        }
    }

    private func toggleLinePrefix(_ prefix: String, alternatePrefix: String) {
        guard let textView else { return }
        let nsText = textView.text as NSString
        let selection = textView.selectedRange
        let safeLoc = min(selection.location, nsText.length)
        let lineRange = nsText.lineRange(for: NSRange(location: safeLoc, length: 0))
        let lineText = nsText.substring(with: lineRange)

        textView.textStorage.beginEditing()
        var cursorDelta = 0
        if lineText.hasPrefix(prefix) {
            let removeRange = NSRange(location: lineRange.location, length: (prefix as NSString).length)
            textView.textStorage.replaceCharacters(in: removeRange, with: "")
            cursorDelta = -(prefix as NSString).length
        } else if lineText.hasPrefix(alternatePrefix) {
            let altRange = NSRange(location: lineRange.location, length: (alternatePrefix as NSString).length)
            let attrPrefix = NSAttributedString(string: prefix, attributes: defaultTypingAttributes(from: nil))
            textView.textStorage.replaceCharacters(in: altRange, with: attrPrefix)
            cursorDelta = (prefix as NSString).length - (alternatePrefix as NSString).length
        } else {
            let insertRange = NSRange(location: lineRange.location, length: 0)
            let attrPrefix = NSAttributedString(string: prefix, attributes: defaultTypingAttributes(from: nil))
            textView.textStorage.replaceCharacters(in: insertRange, with: attrPrefix)
            cursorDelta = (prefix as NSString).length
        }
        textView.textStorage.endEditing()

        let newLoc = max(lineRange.location, min(selection.location + cursorDelta, textView.attributedText.length))
        textView.selectedRange = NSRange(location: newLoc, length: 0)
        textView.typingAttributes = defaultTypingAttributes(from: textView.typingAttributes)
        syncHTML()
    }

    func defaultTypingAttributes(from existing: [NSAttributedString.Key: Any]?) -> [NSAttributedString.Key: Any] {
        var attrs = existing ?? [:]
        if attrs[.font] == nil { attrs[.font] = baseFont }
        attrs[.foregroundColor] = textColor
        return attrs
    }

    private func selectionHasTrait(_ trait: UIFontDescriptor.SymbolicTraits, in attributed: NSAttributedString, range: NSRange) -> Bool {
        var allHave = true
        attributed.enumerateAttribute(.font, in: range, options: []) { value, _, stop in
            let font = (value as? UIFont) ?? baseFont
            if !font.fontDescriptor.symbolicTraits.contains(trait) {
                allHave = false
                stop.pointee = true
            }
        }
        return allHave
    }

    private func selectionHasUnderline(in attributed: NSAttributedString, range: NSRange) -> Bool {
        var allUnderlined = true
        attributed.enumerateAttribute(.underlineStyle, in: range, options: []) { value, _, stop in
            if ((value as? Int) ?? 0) == 0 {
                allUnderlined = false
                stop.pointee = true
            }
        }
        return allUnderlined
    }
}

private struct WYSIWYGTextView: UIViewRepresentable {
    @Binding var htmlText: String
    @ObservedObject var controller: RichTextEditorController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.backgroundColor = .clear
        textView.isScrollEnabled = true
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsEditingTextAttributes = false
        textView.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        textView.font = controller.baseFont
        textView.textColor = controller.textColor
        textView.typingAttributes = controller.defaultTypingAttributes(from: nil)
        textView.delegate = context.coordinator

        controller.textView = textView
        controller.onHTMLChange = { newHTML in
            if htmlText != newHTML {
                htmlText = newHTML
            }
        }

        if !htmlText.isEmpty {
            textView.attributedText = RichTextHelper.nsAttributedString(
                from: htmlText,
                baseFont: controller.baseFont,
                textColor: controller.textColor
            )
        }
        controller.lastSyncedHTML = htmlText
        DispatchQueue.main.async {
            controller.refreshState()
        }
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        controller.onHTMLChange = { newHTML in
            if htmlText != newHTML {
                htmlText = newHTML
            }
        }
        if htmlText != controller.lastSyncedHTML {
            textView.attributedText = RichTextHelper.nsAttributedString(
                from: htmlText,
                baseFont: controller.baseFont,
                textColor: controller.textColor
            )
            controller.lastSyncedHTML = htmlText
            textView.typingAttributes = controller.defaultTypingAttributes(from: nil)
            DispatchQueue.main.async {
                controller.refreshState()
            }
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        let controller: RichTextEditorController

        init(controller: RichTextEditorController) {
            self.controller = controller
        }

        func textViewDidChange(_ textView: UITextView) {
            controller.syncHTML()
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            DispatchQueue.main.async {
                self.controller.refreshState()
            }
        }

        func textView(
            _ textView: UITextView,
            shouldChangeTextIn range: NSRange,
            replacementText text: String
        ) -> Bool {
            // Auto-continue or exit bullet list on Return.
            if text == "\n" {
                let nsText = textView.text as NSString
                let lineRange = nsText.lineRange(for: NSRange(location: range.location, length: 0))
                let lineText = nsText.substring(with: lineRange)
                if lineText.hasPrefix("• ") {
                    let trimmedLine = lineText.trimmingCharacters(in: .newlines)
                    if trimmedLine == "•" || trimmedLine == "• " {
                        // Empty bullet: remove the "• " so user exits the list cleanly.
                        let prefixRange = NSRange(location: lineRange.location, length: min(2, lineRange.length))
                        textView.textStorage.replaceCharacters(in: prefixRange, with: "")
                        textView.selectedRange = NSRange(location: lineRange.location, length: 0)
                        controller.syncHTML()
                        return false
                    } else {
                        let insertion = NSAttributedString(
                            string: "\n• ",
                            attributes: controller.defaultTypingAttributes(from: textView.typingAttributes)
                        )
                        textView.textStorage.replaceCharacters(in: range, with: insertion)
                        textView.selectedRange = NSRange(location: range.location + 3, length: 0)
                        controller.syncHTML()
                        return false
                    }
                }
            }
            return true
        }
    }
}
