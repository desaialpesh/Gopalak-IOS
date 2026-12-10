import SwiftUI

/// Standardized outlined input field with leading icon, optional password visibility toggle,
/// and helper caption matching Android `TextInputLayout.OutlinedBox`.
struct AppTextField: View {
    @Binding var text: String
    let placeholder: String
    let leadingSystemImage: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var autocapitalization: TextInputAutocapitalization = .sentences
    var helperText: String? = nil

    @State private var isPasswordVisible: Bool = false
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 10) {
                Image(systemName: leadingSystemImage)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(isFocused ? AppColors.brandPrimary : AppColors.textMuted)
                    .frame(width: 20)

                Group {
                    if isSecure && !isPasswordVisible {
                        SecureField(
                            "",
                            text: $text,
                            prompt: Text(placeholder).foregroundStyle(AppColors.textMuted)
                        )
                    } else {
                        TextField(
                            "",
                            text: $text,
                            prompt: Text(placeholder).foregroundStyle(AppColors.textMuted)
                        )
                    }
                }
                .font(AppTypography.bodyInput)
                .foregroundStyle(AppColors.textPrimary)
                .keyboardType(keyboardType)
                .textContentType(textContentType)
                .textInputAutocapitalization(autocapitalization)
                .autocorrectionDisabled(isSecure || keyboardType == .emailAddress)
                .focused($isFocused)

                if isSecure {
                    Button {
                        isPasswordVisible.toggle()
                    } label: {
                        Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppColors.textMuted)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPasswordVisible ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: AppMetrics.inputRadius, style: .continuous)
                    .fill(AppColors.inputBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppMetrics.inputRadius, style: .continuous)
                    .stroke(
                        isFocused ? AppColors.brandPrimary : AppColors.inputBorder,
                        lineWidth: isFocused ? 1.5 : 1.0
                    )
            )

            if let helperText, !helperText.isEmpty {
                Text(helperText)
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textMuted)
                    .padding(.leading, 4)
            }
        }
    }
}
