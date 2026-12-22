import SwiftUI

/// Reusable rich-text HTML editor with a compact formatting toolbar and live preview.
struct RichTextEditorView: View {
    @Binding var text: String
    let placeholder: String
    var minHeight: CGFloat = 130

    @State private var isPreview = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            toolbar
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(AppColors.purpleContainer.opacity(0.35))

            Divider()
                .overlay(AppColors.inputBorder)

            if isPreview {
                ScrollView {
                    let preview = RichTextHelper.attributedString(from: text)
                    Text(String(preview.characters).isEmpty ? AttributedString(placeholder) : preview)
                        .font(AppTypography.bodyInput)
                        .foregroundStyle(String(preview.characters).isEmpty ? AppColors.textMuted : AppColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                }
                .frame(minHeight: minHeight, maxHeight: minHeight + 80)
            } else {
                TextEditor(text: $text)
                    .font(AppTypography.bodyInput)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: minHeight)
                    .padding(6)
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text(placeholder)
                                .font(AppTypography.bodyInput)
                                .foregroundStyle(AppColors.textMuted)
                                .padding(.top, 14)
                                .padding(.leading, 11)
                                .allowsHitTesting(false)
                        }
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
        HStack(spacing: 6) {
            formatButton(systemName: "bold", label: "B") {
                appendTag("<b></b>")
            }
            formatButton(systemName: "italic", label: "I") {
                appendTag("<i></i>")
            }
            formatButton(systemName: "underline", label: "U") {
                appendTag("<u></u>")
            }
            formatButton(systemName: "list.bullet", label: "List") {
                if text.contains("<ul>") && !text.hasSuffix("</ul>") {
                    appendTag("\n<li></li>")
                } else {
                    appendTag((text.isEmpty || text.hasSuffix("\n") ? "" : "\n") + "<ul>\n<li></li>\n</ul>")
                }
            }
            formatButton(systemName: "text.quote", label: "Quote") {
                appendTag((text.isEmpty || text.hasSuffix("\n") ? "" : "\n") + "<blockquote></blockquote>")
            }

            Spacer()

            Button {
                isPreview.toggle()
            } label: {
                Label(isPreview ? "Edit" : "Preview", systemImage: isPreview ? "pencil" : "eye")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isPreview ? .white : AppColors.brandPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(isPreview ? AppColors.brandPrimary : AppColors.purpleContainer)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private func formatButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 7).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(AppColors.inputBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(isPreview)
        .opacity(isPreview ? 0.45 : 1)
        .accessibilityLabel(label)
    }

    private func appendTag(_ snippet: String) {
        if text.isEmpty || text.hasSuffix(" ") || text.hasSuffix("\n") || snippet.hasPrefix("\n") {
            text += snippet
        } else {
            text += " " + snippet
        }
    }
}
