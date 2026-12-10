import SwiftUI

/// Secondary outlined button matching `btnContinueGuest` in Android.
struct OutlinedButton: View {
    let title: String
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(AppTypography.buttonSecondary)
                .foregroundStyle(AppColors.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: AppMetrics.buttonSecondaryHeight)
                .background(
                    RoundedRectangle(cornerRadius: AppMetrics.buttonSecondaryRadius, style: .continuous)
                        .fill(AppColors.inputBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppMetrics.buttonSecondaryRadius, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.6 : 1.0)
    }
}
