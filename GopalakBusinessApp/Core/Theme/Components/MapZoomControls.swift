import SwiftUI
import MapKit

/// Floating map controls (Satellite/Normal toggle, Current Location, and `+` / `-` zoom)
/// matching Android's floating controls on map screens.
struct MapZoomControls: View {
    @Environment(LanguageManager.self) private var languageManager

    let onZoomIn: () -> Void
    let onZoomOut: () -> Void
    var isSatellite: Binding<Bool>? = nil
    var onCurrentLocation: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 10) {
            if isSatellite != nil || onCurrentLocation != nil {
                VStack(spacing: 0) {
                    if let isSatellite {
                        Button {
                            isSatellite.wrappedValue.toggle()
                        } label: {
                            Image(systemName: isSatellite.wrappedValue ? "globe.americas.fill" : "map")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(isSatellite.wrappedValue ? AppColors.brandPrimary : AppColors.textPrimary)
                                .frame(width: 42, height: 42)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isSatellite.wrappedValue ? "Normal Map" : "Satellite Map")

                        if onCurrentLocation != nil {
                            Divider()
                                .frame(width: 28)
                        }
                    }

                    if let onCurrentLocation {
                        Button(action: onCurrentLocation) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(AppColors.brandPrimary)
                                .frame(width: 42, height: 42)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Current Location")
                    }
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
