import SwiftUI
import PhotosUI

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct AddBusinessView: View {
    @Environment(LanguageManager.self) private var languageManager
    @Environment(AppSessionStore.self) private var sessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var selectedCategoryId: String = CategoryRepository.shared.categories.first?.id ?? ""
    @State private var selectedSubcategoryId: String = ""
    @State private var subcategory: String = ""
    @State private var address: String = ""
    @State private var selectedDistrictId: String = GujaratLocationRepository.defaultDistrictId
    @State private var selectedCityId: String = GujaratLocationRepository.defaultCityId
    @State private var phone: String = ""
    @State private var whatsapp: String = ""
    @State private var hours: String = ""
    @State private var priceRange: String = ""
    @State private var descriptionText: String = ""

    @State private var latitude: Double = 0.0
    @State private var longitude: Double = 0.0
    @State private var showLocationPicker = false

    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage] = []

    @State private var isSubmitting = false
    @State private var feedbackMessage: String? = nil

    var existingBusiness: Business? = nil

    private let categories = CategoryRepository.shared.categories
    private let districts = GujaratLocationRepository.shared.districts
    private let imageUploadService = ImageUploadService()

    private var citiesForSelectedDistrict: [GujaratCity] {
        GujaratLocationRepository.shared.district(for: selectedDistrictId)?.cities ?? []
    }

    private var subcategoriesForSelectedCategory: [BusinessSubcategory] {
        CategoryRepository.shared.category(for: selectedCategoryId)?.subcategories ?? []
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            AppCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.Owner.registerSubtitle(languageManager))
                        .font(AppTypography.subheader)
                        .foregroundStyle(AppColors.textSecondary)

                    AppTextField(text: $name, placeholder: L10n.Owner.shopName(languageManager), leadingSystemImage: "storefront")

                    Picker(L10n.Owner.selectCategory(languageManager), selection: $selectedCategoryId) {
                        ForEach(categories) { cat in
                            Text(L10n.Home.categoryName(cat.nameKey, languageManager)).tag(cat.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppColors.brandPrimary)
                    .onChange(of: selectedCategoryId) { _, _ in
                        if let firstSub = subcategoriesForSelectedCategory.first {
                            selectedSubcategoryId = firstSub.id
                            subcategory = L10n.Common.localized(firstSub.nameKey, languageManager)
                        }
                    }

                    if !subcategoriesForSelectedCategory.isEmpty {
                        Picker(L10n.Owner.subcategory(languageManager), selection: $selectedSubcategoryId) {
                            ForEach(subcategoriesForSelectedCategory) { sub in
                                Text(L10n.Common.localized(sub.nameKey, languageManager)).tag(sub.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(AppColors.brandPrimary)
                        .onChange(of: selectedSubcategoryId) { _, newId in
                            if let match = subcategoriesForSelectedCategory.first(where: { $0.id == newId }) {
                                subcategory = L10n.Common.localized(match.nameKey, languageManager)
                            }
                        }
                    } else {
                        AppTextField(text: $subcategory, placeholder: L10n.Owner.subcategory(languageManager), leadingSystemImage: "tag")
                    }
                    AppTextField(text: $address, placeholder: L10n.Owner.address(languageManager), leadingSystemImage: "mappin")

                    // District & City Pickers (Gujarat 33 Districts)
                    Picker(L10n.Owner.selectDistrict(languageManager), selection: $selectedDistrictId) {
                        ForEach(districts) { dist in
                            Text(L10n.Common.localized(dist.nameKey, languageManager)).tag(dist.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppColors.brandPrimary)
                    .onChange(of: selectedDistrictId) { _, _ in
                        if let firstCity = citiesForSelectedDistrict.first {
                            selectedCityId = firstCity.id
                        }
                    }

                    if !citiesForSelectedDistrict.isEmpty {
                        Picker(L10n.Owner.selectCity(languageManager), selection: $selectedCityId) {
                            ForEach(citiesForSelectedDistrict) { city in
                                Text(L10n.Common.localized(city.nameKey, languageManager)).tag(city.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(AppColors.brandPrimary)
                    }

                    // Map Location Picker
                    OutlinedButton(
                        title: latitude != 0
                        ? "\(L10n.Owner.locationSelected(languageManager)) (\(String(format: "%.3f, %.3f", latitude, longitude)))"
                        : L10n.Owner.pickLocation(languageManager)
                    ) {
                        showLocationPicker = true
                    }

                    // Photo Picker
                    PhotosPicker(
                        selection: $selectedPhotoItems,
                        maxSelectionCount: 5,
                        matching: .images
                    ) {
                        Label(
                            selectedImages.isEmpty
                            ? L10n.Owner.addPhotos(languageManager)
                            : "\(L10n.Owner.addPhotos(languageManager)) (\(selectedImages.count))",
                            systemImage: "photo.on.rectangle.angled"
                        )
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(AppColors.brandPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.purpleContainer.opacity(0.5)))
                    }
                    .onChange(of: selectedPhotoItems) { _, newItems in
                        Task { await loadSelectedPhotos(newItems) }
                    }

                    AppTextField(text: $phone, placeholder: L10n.Owner.phone(languageManager), leadingSystemImage: "phone", keyboardType: .phonePad)
                    AppTextField(text: $whatsapp, placeholder: L10n.Owner.whatsapp(languageManager), leadingSystemImage: "message", keyboardType: .phonePad)
                    AppTextField(text: $hours, placeholder: L10n.Owner.hours(languageManager), leadingSystemImage: "clock")
                    AppTextField(text: $priceRange, placeholder: L10n.Owner.priceRange(languageManager), leadingSystemImage: "indianrupeesign")
                    AppTextField(text: $descriptionText, placeholder: L10n.Owner.description(languageManager), leadingSystemImage: "text.alignleft")

                    if let feedbackMessage {
                        Text(feedbackMessage)
                            .font(AppTypography.subheader)
                            .foregroundStyle(AppColors.verifiedGreen)
                    }

                    PrimaryButton(
                        title: L10n.Owner.submitBtn(languageManager),
                        trailingSystemImage: nil,
                        isLoading: isSubmitting,
                        isDisabled: name.trimmingCharacters(in: .whitespaces).isEmpty || phone.trimmingCharacters(in: .whitespaces).isEmpty
                    ) {
                        Task { await submitBusiness() }
                    }
                    .padding(.top, 6)
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(existingBusiness == nil ? L10n.Owner.registerBusiness(languageManager) : L10n.Owner.editBusiness(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .onAppear {
            if selectedSubcategoryId.isEmpty, let firstSub = subcategoriesForSelectedCategory.first {
                selectedSubcategoryId = firstSub.id
                if subcategory.isEmpty {
                    subcategory = L10n.Common.localized(firstSub.nameKey, languageManager)
                }
            }
            if let existing = existingBusiness, name.isEmpty {
                name = existing.name
                selectedCategoryId = existing.categoryId.isEmpty ? selectedCategoryId : existing.categoryId
                selectedSubcategoryId = existing.subcategoryId
                subcategory = existing.subcategory
                address = existing.address
                selectedDistrictId = existing.districtId.isEmpty ? selectedDistrictId : existing.districtId
                selectedCityId = existing.cityId.isEmpty ? selectedCityId : existing.cityId
                phone = existing.phone
                whatsapp = existing.whatsapp
                hours = existing.hours
                priceRange = existing.priceRange
                descriptionText = existing.description
                latitude = existing.latitude
                longitude = existing.longitude
            }
        }
        .sheet(isPresented: $showLocationPicker) {
            LocationPickerView(latitude: $latitude, longitude: $longitude)
        }
    }

    private func loadSelectedPhotos(_ items: [PhotosPickerItem]) async {
        var loaded: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                loaded.append(img)
            }
        }
        selectedImages = loaded
    }

    private func submitBusiness() async {
        guard case .authenticated(let user) = sessionStore.sessionState else {
            sessionStore.requireAuthentication()
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            feedbackMessage = L10n.Common.genericError(languageManager)
            return
        }

        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.businesses)
        let docRef = existingBusiness.map { db.document($0.id) } ?? db.document()
        let businessId = docRef.documentID

        let uploadedIds = (try? await imageUploadService.uploadImages(
            selectedImages,
            type: "BUSINESS",
            ownerId: businessId
        )) ?? []

        let selectedCat = categories.first { $0.id == selectedCategoryId }
        let catName = selectedCat.map { L10n.Home.categoryName($0.nameKey, languageManager) } ?? selectedCategoryId
        let now = Int64(Date().timeIntervalSince1970 * 1000)

        let payload: [String: Any] = [
            "id": businessId,
            "ownerId": user.uid,
            "name": name.trimmingCharacters(in: .whitespacesAndNewlines),
            "category": catName,
            "categoryId": selectedCategoryId,
            "subcategory": subcategory.trimmingCharacters(in: .whitespacesAndNewlines),
            "subcategoryId": selectedSubcategoryId,
            "description": descriptionText.trimmingCharacters(in: .whitespacesAndNewlines),
            "address": address.trimmingCharacters(in: .whitespacesAndNewlines),
            "districtId": selectedDistrictId,
            "cityId": selectedCityId,
            "latitude": latitude,
            "longitude": longitude,
            "phone": phone.trimmingCharacters(in: .whitespacesAndNewlines),
            "whatsapp": whatsapp.trimmingCharacters(in: .whitespacesAndNewlines),
            "hours": hours.trimmingCharacters(in: .whitespacesAndNewlines),
            "priceRange": priceRange.trimmingCharacters(in: .whitespacesAndNewlines),
            "imageIds": uploadedIds.isEmpty ? (existingBusiness?.imageIds ?? []) : uploadedIds,
            "primaryImageId": uploadedIds.first ?? (existingBusiness?.primaryImageId ?? ""),
            "status": existingBusiness?.status ?? Business.statusPending,
            "viewsCount": existingBusiness?.viewsCount ?? 1,
            "rating": existingBusiness?.rating ?? 4.5,
            "isFeatured": existingBusiness?.isFeatured ?? false,
            "updatedAt": now
        ]

        do {
            try await docRef.setData(payload, merge: true)
            feedbackMessage = L10n.Owner.submittedSuccess(languageManager)
            try? await Task.sleep(for: .seconds(1))
            dismiss()
        } catch {
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
        #else
        feedbackMessage = L10n.Common.genericError(languageManager)
        #endif
    }
}
