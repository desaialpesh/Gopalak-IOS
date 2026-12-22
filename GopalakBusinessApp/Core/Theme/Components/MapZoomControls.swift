import SwiftUI
import MapKit

/// Floating `+` / `-` zoom controls matching Android's `cardZoomControls` on map screens.
struct MapZoomControls: View {
    @Environment(LanguageManager.self) private var languageManager

    let onZoomIn: () -> Void
    let onZoomOut: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onZoomIn) {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.Map.zoomIn(languageManager))

            Divider()
                .frame(width: 28)

            Button(action: onZoomOut) {
                Image(systemName: "minus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.Map.zoomOut(languageManager))
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: Color.black.opacity(0.14), radius: 6, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppColors.inputBorder.opacity(0.7), lineWidth: 1)
        )
    }

    /// Returns a clamped `MKCoordinateRegion` scaled by `factor` (< 1 zooms in, > 1 zooms out).
    static func adjustedRegion(_ region: MKCoordinateRegion, factor: Double) -> MKCoordinateRegion {
        let minDelta = 0.002
        let maxDelta = 60.0
        let newLatDelta = min(max(region.span.latitudeDelta * factor, minDelta), maxDelta)
        let newLngDelta = min(max(region.span.longitudeDelta * factor, minDelta), maxDelta)
        return MKCoordinateRegion(
            center: region.center,
            span: MKCoordinateSpan(latitudeDelta: newLatDelta, longitudeDelta: newLngDelta)
        )
    }
}
