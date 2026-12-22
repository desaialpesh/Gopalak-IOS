import SwiftUI
import MapKit

struct LocationPickerView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.dismiss) private var dismiss

    @Binding var latitude: Double
    @Binding var longitude: Double

    @State private var cameraPosition: MapCameraPosition
    @State private var visibleRegion: MKCoordinateRegion
    @State private var selectedCoordinate: CLLocationCoordinate2D

    @State private var searchQuery: String = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>? = nil
    @State private var isSatellite = false
    @State private var locationService = LocationService()
    @State private var pendingCenterOnLocation = false

    init(latitude: Binding<Double>, longitude: Binding<Double>) {
        self._latitude = latitude
        self._longitude = longitude
        let initialLat = latitude.wrappedValue != 0 ? latitude.wrappedValue : 24.2585
        let initialLng = longitude.wrappedValue != 0 ? longitude.wrappedValue : 72.1907
        let coord = CLLocationCoordinate2D(latitude: initialLat, longitude: initialLng)
        let region = MKCoordinateRegion(center: coord, span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
        self._selectedCoordinate = State(initialValue: coord)
        self._visibleRegion = State(initialValue: region)
        self._cameraPosition = State(initialValue: .region(region))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MapReader { proxy in
                    Map(position: $cameraPosition) {
                        UserAnnotation()
                        Marker(
                            L10n.Owner.locationSelected(languageManager),
                            coordinate: selectedCoordinate
                        )
                        .tint(AppColors.brandPrimary)
                    }
                    .mapStyle(isSatellite ? .hybrid(elevation: .realistic) : .standard)
                    .mapControls {
                        MapCompass()
                    }
                    .onMapCameraChange(frequency: .continuous) { context in
                        visibleRegion = context.region
                    }
                    .onTapGesture { point in
                        searchResults = []
                        if let coord = proxy.convert(point, from: .local) {
                            selectedCoordinate = coord
                        }
                    }
                }

                // Floating Search Bar & Results Dropdown
                VStack(spacing: 8) {
                    searchBar
                    if !searchResults.isEmpty {
                        resultsDropdown
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)

                // Floating Zoom Controls
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        MapZoomControls(
                            onZoomIn: { zoomMap(factor: 0.5) },
                            onZoomOut: { zoomMap(factor: 2.0) },
                            isSatellite: $isSatellite,
                            onCurrentLocation: centerOnCurrentLocation
                        )
                    }
                    .padding(.trailing, 14)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(L10n.Owner.pickLocation(languageManager))
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: locationService.currentCoordinate?.latitude) { _, _ in
                if pendingCenterOnLocation, let coord = locationService.currentCoordinate {
                    pendingCenterOnLocation = false
                    movePinAndCenter(to: coord)
                }
            }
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

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppColors.textMuted)

            TextField(
                "",
                text: $searchQuery,
                prompt: Text(L10n.Home.searchPlaceholder(languageManager)).foregroundStyle(AppColors.textMuted)
            )
            .font(AppTypography.bodyInput)
            .foregroundStyle(AppColors.textPrimary)
            .submitLabel(.search)
            .onSubmit {
                searchTask?.cancel()
                Task { await performSearch(query: searchQuery) }
            }
            .onChange(of: searchQuery) { _, newValue in
                searchTask?.cancel()
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                guard trimmed.count >= 2 else {
                    searchResults = []
                    return
                }
                searchTask = Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    guard !Task.isCancelled else { return }
                    await performSearch(query: trimmed)
                }
            }

            if isSearching {
                ProgressView()
                    .controlSize(.small)
            } else if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                    searchResults = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(AppColors.textMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: Color.black.opacity(0.12), radius: 6, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppColors.inputBorder.opacity(0.7), lineWidth: 1)
        )
    }

    private var resultsDropdown: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(searchResults.prefix(5).enumerated()), id: \.offset) { index, item in
                    Button {
                        selectSearchResult(item)
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(AppColors.brandPrimary)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name ?? L10n.Owner.locationSelected(languageManager))
                                    .font(AppTypography.fieldLabel)
                                    .foregroundStyle(AppColors.textPrimary)
                                    .lineLimit(1)

                                if let subtitle = item.placemark.title, !subtitle.isEmpty {
                                    Text(subtitle)
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                        .lineLimit(2)
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < min(searchResults.count, 5) - 1 {
                        Divider().padding(.leading, 40)
                    }
                }
            }
        }
        .frame(maxHeight: 220)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: Color.black.opacity(0.12), radius: 8, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppColors.inputBorder.opacity(0.7), lineWidth: 1)
        )
    }

    private func performSearch(query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResults = []
            return
        }
        isSearching = true
        defer { isSearching = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.region = visibleRegion

        let search = MKLocalSearch(request: request)
        if let response = try? await search.start() {
            searchResults = response.mapItems
        }
    }

    private func selectSearchResult(_ item: MKMapItem) {
        let coord = item.placemark.coordinate
        selectedCoordinate = coord
        searchResults = []
        if let name = item.name, !name.isEmpty {
            searchQuery = name
        }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)

        let target = MKCoordinateRegion(
            center: coord,
            span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
        )
        visibleRegion = target
        withAnimation(.easeInOut(duration: 0.3)) {
            cameraPosition = .region(target)
        }
    }

    private func zoomMap(factor: Double) {
        let target = MapZoomControls.adjustedRegion(visibleRegion, factor: factor)
        visibleRegion = target
        withAnimation(.easeInOut(duration: 0.25)) {
            cameraPosition = .region(target)
        }
    }

    private func centerOnCurrentLocation() {
        if let coord = locationService.currentCoordinate {
            movePinAndCenter(to: coord)
        } else {
            pendingCenterOnLocation = true
            locationService.requestLocation()
        }
    }

    private func movePinAndCenter(to coord: CLLocationCoordinate2D) {
        selectedCoordinate = coord
        let target = MKCoordinateRegion(
            center: coord,
            span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
        )
        visibleRegion = target
        withAnimation(.easeInOut(duration: 0.3)) {
            cameraPosition = .region(target)
        }
    }
}
