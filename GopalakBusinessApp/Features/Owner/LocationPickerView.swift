import SwiftUI
import MapKit

struct LocationPickerView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss

    @Binding var latitude: Double
    @Binding var longitude: Double

    @State private var cameraPosition: MapCameraPosition
    @State private var selectedCoordinate: CLLocationCoordinate2D

    init(latitude: Binding<Double>, longitude: Binding<Double>) {
        self._latitude = latitude
        self._longitude = longitude
        let initialLat = latitude.wrappedValue != 0 ? latitude.wrappedValue : 24.2585
        let initialLng = longitude.wrappedValue != 0 ? longitude.wrappedValue : 72.1907
        let coord = CLLocationCoordinate2D(latitude: initialLat, longitude: initialLng)
        self._selectedCoordinate = State(initialValue: coord)
        self._cameraPosition = State(initialValue: .region(
            MKCoordinateRegion(center: coord, span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
        ))
    }

    var body: some View {
        NavigationStack {
            MapReader { proxy in
                Map(position: $cameraPosition) {
                    Marker(
                        L10n.Owner.locationSelected(languageManager),
                        coordinate: selectedCoordinate
                    )
                    .tint(AppColors.brandPrimary)
                }
                .onTapGesture { point in
                    if let coord = proxy.convert(point, from: .local) {
                        selectedCoordinate = coord
                    }
                }
            }
            .navigationTitle(L10n.Owner.pickLocation(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.Common.cancel(languageManager)) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.Common.ok(languageManager)) {
                        latitude = selectedCoordinate.latitude
                        longitude = selectedCoordinate.longitude
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
