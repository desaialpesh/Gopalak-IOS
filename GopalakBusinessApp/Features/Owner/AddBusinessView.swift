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
    @State private var timings = BusinessTimings()
    @State private var descriptionText: String = ""

    @State private var latitude: Double = 0.0
    @State private var longitude: Double = 0.0
    @State private var showLocationPicker = false

    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage] = []
    @State private var existingImageIds: [String] = []
    @State private var primaryImageId: String = ""
    @State private var selectedCoverNewIndex: Int? = nil

    @State private var isSubmitting = false
    @State private var feedbackMessage: String? = nil
    @State private var feedbackIsError = false
    @State private var hasLoadedExisting = false
    @State private var allowReviews: Bool = true
    @State private var reviewsCount: Int = 0
    @State private var rating: Double = 0.0
    @State private var teamMembers: [TeamMember] = []
    @State private var newMemberContact: String = ""
    @State private var newMemberRole: String = TeamMember.roleManager
    @State private var teamError: String? = nil
    @State private var isSearchingMember = false
    @State private var searchedMemberUser: User? = nil
    @State private var memberSearchNotFound = false
    @State private var customTags: [String] = []
    @State private var newTagText: String = ""
    @State private var tagError: String? = nil

    var existingBusiness: Business? = nil
    var showsCancelButton: Bool = false
    var onSaved: (() -> Void)? = nil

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
                        if !subcategoriesForSelectedCategory.contains(where: { $0.id == selectedSubcategoryId }),
                           let firstSub = subcategoriesForSelectedCategory.first {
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
                        if !citiesForSelectedDistrict.contains(where: { $0.id == selectedCityId }),
                           let firstCity = citiesForSelectedDistrict.first {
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

                    // Photo Picker & Gallery Management
                    let totalPhotoCount = existingImageIds.count + selectedImages.count
                    let remainingPhotoSlots = max(1, 10 - existingImageIds.count)
                    PhotosPicker(
                        selection: $selectedPhotoItems,
                        maxSelectionCount: remainingPhotoSlots,
                        matching: .images
                    ) {
                        Label(
                            totalPhotoCount == 0
                            ? L10n.Owner.addPhotos(languageManager)
                            : "\(L10n.Owner.addPhotos(languageManager)) (\(totalPhotoCount)/10)",
                            systemImage: "photo.on.rectangle.angled"
                        )
                        .font(AppTypography.buttonSecondary)
                        .foregroundStyle(AppColors.brandPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.purpleContainer.opacity(0.5)))
                    }
                    .disabled(totalPhotoCount >= 10)
                    .opacity(totalPhotoCount >= 10 ? 0.5 : 1)
                    .onChange(of: selectedPhotoItems) { _, newItems in
                        Task { await loadSelectedPhotos(newItems) }
                    }

                    if !existingImageIds.isEmpty || !selectedImages.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                if let existing = existingBusiness, canModerateReviews {
                                    ForEach(existingImageIds, id: \.self) { imgId in
                                        let isCover = selectedCoverNewIndex == nil && (primaryImageId == imgId || (primaryImageId.isEmpty && existingImageIds.first == imgId))
                                        ZStack(alignment: .topTrailing) {
                                            ZStack(alignment: .bottomLeading) {
                                                AsyncImage(url: ImageUrlProvider.businessImageURL(businessId: existing.id, imageId: imgId)) { phase in
                                                    switch phase {
                                                    case .success(let img):
                                                        img.resizable().scaledToFill()
                                                    default:
                                                        AppColors.inputBackground
                                                    }
                                                }
                                                .frame(width: 76, height: 76)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(isCover ? AppColors.brandPrimary : AppColors.inputBorder, lineWidth: isCover ? 2 : 1)
                                                )

                                                if isCover {
                                                    Text("Cover")
                                                        .font(.system(size: 9, weight: .bold))
                                                        .foregroundStyle(.white)
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(Capsule().fill(AppColors.brandPrimary))
                                                        .padding(4)
                                                }
                                            }
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                primaryImageId = imgId
                                                selectedCoverNewIndex = nil
                                            }

                                            Button {
                                                existingImageIds.removeAll { $0 == imgId }
                                                if primaryImageId == imgId {
                                                    primaryImageId = existingImageIds.first ?? ""
                                                }
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundStyle(.white, Color.black.opacity(0.65))
                                            }
                                            .buttonStyle(.plain)
                                            .offset(x: 4, y: -4)
                                        }
                                        .padding(.top, 4)
                                        .padding(.trailing, 4)
                                    }
                                }

                                ForEach(Array(selectedImages.enumerated()), id: \.offset) { idx, image in
                                    let isNewCover = selectedCoverNewIndex == idx || (selectedCoverNewIndex == nil && existingImageIds.isEmpty && idx == 0)
                                    ZStack(alignment: .topTrailing) {
                                        ZStack(alignment: .bottomLeading) {
                                            Image(uiImage: image)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 76, height: 76)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(isNewCover ? AppColors.brandPrimary : AppColors.inputBorder, lineWidth: isNewCover ? 2 : 1)
                                                )

                                            if isNewCover {
                                                Text("Cover")
                                                    .font(.system(size: 9, weight: .bold))
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Capsule().fill(AppColors.brandPrimary))
                                                    .padding(4)
                                            }
                                        }
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            selectedCoverNewIndex = idx
                                            primaryImageId = ""
                                        }

                                        Button {
                                            selectedImages.remove(at: idx)
                                            if let coverIdx = selectedCoverNewIndex {
                                                if coverIdx == idx {
                                                    selectedCoverNewIndex = nil
                                                } else if coverIdx > idx {
                                                    selectedCoverNewIndex = coverIdx - 1
                                                }
                                            }
                                            if idx < selectedPhotoItems.count {
                                                selectedPhotoItems.remove(at: idx)
                                            }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(.white, Color.black.opacity(0.65))
                                        }
                                        .buttonStyle(.plain)
                                        .offset(x: 4, y: -4)
                                    }
                                    .padding(.top, 4)
                                    .padding(.trailing, 4)
                                }
                            }
                        }
                    }

                    AppTextField(text: $phone, placeholder: L10n.Owner.phone(languageManager), leadingSystemImage: "phone", keyboardType: .phonePad)
                    AppTextField(text: $whatsapp, placeholder: L10n.Owner.whatsapp(languageManager), leadingSystemImage: "message", keyboardType: .phonePad)
                    timingsSection
                    RichTextEditorView(
                        text: $descriptionText,
                        placeholder: L10n.Owner.description(languageManager),
                        minHeight: 110
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(isOn: $allowReviews) {
                            Text(L10n.Reviews.allowReviewsTitle(languageManager))
                                .font(AppTypography.fieldLabel)
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        .tint(AppColors.brandPrimary)

                        if let existing = existingBusiness, canModerateReviews {
                            NavigationLink {
                                ManageReviewsView(business: existing) { allow, count, newRating in
                                    allowReviews = allow
                                    reviewsCount = count
                                    rating = newRating
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.Reviews.manageTitle(languageManager))
                                            .font(AppTypography.fieldLabel)
                                            .foregroundStyle(AppColors.brandPrimary)
                                        Text(
                                            reviewsCount > 0
                                                ? L10n.Reviews.summaryLine(reviewsCount, rating, languageManager)
                                                : L10n.Reviews.noReviewsYet(languageManager)
                                        )
                                            .font(AppTypography.caption)
                                            .foregroundStyle(AppColors.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(AppColors.textMuted)
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.purpleContainer.opacity(0.35)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)

                    if canManageTeamMembers {
                        teamAccessSection
                    }

                    customTagsSection

                    if let feedbackMessage {
                        Text(feedbackMessage)
                            .font(AppTypography.subheader)
                            .foregroundStyle(feedbackIsError ? AppColors.error : AppColors.verifiedGreen)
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
        .toolbar {
            if showsCancelButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.Common.cancel(languageManager)) {
                        dismiss()
                    }
                }
            }
        }
        .hideBottomChrome()
        .onAppear {
            if let existing = existingBusiness {
                guard !hasLoadedExisting else { return }
                hasLoadedExisting = true
                name = existing.name
                selectedCategoryId = existing.categoryId.isEmpty ? selectedCategoryId : existing.categoryId
                selectedSubcategoryId = existing.subcategoryId
                subcategory = existing.subcategory
                address = existing.address
                selectedDistrictId = existing.districtId.isEmpty ? selectedDistrictId : existing.districtId
                selectedCityId = existing.cityId.isEmpty ? selectedCityId : existing.cityId
                phone = existing.phone
                whatsapp = existing.whatsapp
                timings = existing.timings ?? BusinessTimings()
                descriptionText = existing.description
                allowReviews = existing.allowReviews
                reviewsCount = existing.reviewsCount
                rating = existing.rating
                teamMembers = existing.teamMembers
                customTags = existing.customTags
                existingImageIds = existing.imageIds
                primaryImageId = existing.primaryImageId
                latitude = existing.latitude
                longitude = existing.longitude
            } else if selectedSubcategoryId.isEmpty, let firstSub = subcategoriesForSelectedCategory.first {
                selectedSubcategoryId = firstSub.id
                if subcategory.isEmpty {
                    subcategory = L10n.Common.localized(firstSub.nameKey, languageManager)
                }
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
        if let coverIdx = selectedCoverNewIndex, !loaded.indices.contains(coverIdx) {
            selectedCoverNewIndex = nil
        }
    }

    private var timingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L10n.Timings.sectionTitle(languageManager), systemImage: "clock")
                .font(AppTypography.fieldLabel)
                .foregroundStyle(AppColors.textPrimary)

            timingRow(
                label: L10n.Timings.monFri(languageManager),
                isClosed: $timings.monFriClosed,
                startTime: $timings.monFriStart,
                endTime: $timings.monFriEnd,
                defaultStart: "9:00 AM",
                defaultEnd: "7:00 PM"
            )
            timingRow(
                label: L10n.Timings.saturday(languageManager),
                isClosed: $timings.satClosed,
                startTime: $timings.satStart,
                endTime: $timings.satEnd,
                defaultStart: "9:30 AM",
                defaultEnd: "2:00 PM"
            )
            timingRow(
                label: L10n.Timings.sunday(languageManager),
                isClosed: $timings.sunClosed,
                startTime: $timings.sunStart,
                endTime: $timings.sunEnd,
                defaultStart: "10:00 AM",
                defaultEnd: "2:00 PM"
            )
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.inputBackground))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.inputBorder, lineWidth: 1))
    }

    private func timingRow(
        label: String,
        isClosed: Binding<Bool>,
        startTime: Binding<String>,
        endTime: Binding<String>,
        defaultStart: String,
        defaultEnd: String
    ) -> some View {
        let isOpen = Binding<Bool>(
            get: { !isClosed.wrappedValue },
            set: { isClosed.wrappedValue = !$0 }
        )
        let startDate = Binding<Date>(
            get: { BusinessTimings.date(from: startTime.wrappedValue, fallback: defaultStart) },
            set: { startTime.wrappedValue = BusinessTimings.string(from: $0) }
        )
        let endDate = Binding<Date>(
            get: { BusinessTimings.date(from: endTime.wrappedValue, fallback: defaultEnd) },
            set: { endTime.wrappedValue = BusinessTimings.string(from: $0) }
        )

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(AppTypography.fieldLabel)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                if isClosed.wrappedValue {
                    Text(L10n.Timings.closed(languageManager))
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppColors.borderLight))
                }
                Toggle("", isOn: isOpen)
                    .labelsHidden()
                    .tint(AppColors.brandPrimary)
            }

            if !isClosed.wrappedValue {
                HStack(spacing: 8) {
                    DatePicker("", selection: startDate, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                    Text("–")
                        .foregroundStyle(AppColors.textSecondary)
                    DatePicker("", selection: endDate, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                    Spacer()
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var canManageTeamMembers: Bool {
        guard let existing = existingBusiness else { return true }
        if case .authenticated(let user) = sessionStore.sessionState {
            return existing.canManageTeam(uid: user.uid)
        }
        return false
    }

    private var canModerateReviews: Bool {
        guard let existing = existingBusiness else { return false }
        if case .authenticated(let user) = sessionStore.sessionState {
            return existing.canModerateReviews(uid: user.uid, email: user.email, phone: user.mobileNumber)
        }
        return false
    }

    private var teamAccessSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L10n.Team.sectionTitle(languageManager), systemImage: "person.2.fill")
                .font(AppTypography.fieldLabel)
                .foregroundStyle(AppColors.textPrimary)

            Text(L10n.Team.subtitle(languageManager))
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)

            // 1. Search by mobile number or email
            HStack(spacing: 8) {
                TextField(
                    "",
                    text: $newMemberContact,
                    prompt: Text(L10n.Team.contactHint(languageManager)).foregroundStyle(AppColors.textMuted)
                )
                .font(AppTypography.bodyInput)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit {
                    Task { await searchMemberByMobile() }
                }
                .onChange(of: newMemberContact) { _, _ in
                    searchedMemberUser = nil
                    memberSearchNotFound = false
                    teamError = nil
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))

                Button {
                    Task { await searchMemberByMobile() }
                } label: {
                    HStack(spacing: 5) {
                        if isSearchingMember {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        Text(L10n.Team.searchBtn(languageManager))
                            .font(AppTypography.badge)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.brandPrimary))
                }
                .buttonStyle(.plain)
                .disabled(isSearchingMember || newMemberContact.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            // 2. Search Result Preview / Error
            if let foundUser = searchedMemberUser {
                HStack(spacing: 10) {
                    let displayName = foundUser.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? foundUser.email
                        : foundUser.fullName
                    let initials = displayName
                        .split(whereSeparator: \.isWhitespace)
                        .prefix(2)
                        .compactMap { $0.first.map(String.init) }
                        .joined()
                        .uppercased()

                    Text(initials.isEmpty ? "U" : initials)
                        .font(AppTypography.badge)
                        .foregroundStyle(AppColors.verifiedGreen)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(AppColors.tealContainer))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayName)
                            .font(AppTypography.fieldLabel)
                            .foregroundStyle(AppColors.textPrimary)
                        if !foundUser.mobileNumber.isEmpty {
                            Text(foundUser.mobileNumber)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }

                    Spacer()

                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(AppColors.verifiedGreen)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.tealContainer.opacity(0.35)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.verifiedGreen.opacity(0.5), lineWidth: 1))
            } else if memberSearchNotFound {
                Text(L10n.Team.userNotFound(languageManager))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.amberDarkText)
            }

            if let teamError {
                Text(teamError)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
            }

            // 3. Role selection + Add Member action row
            HStack(spacing: 10) {
                Menu {
                    ForEach(TeamMember.allRoles, id: \.self) { role in
                        Button(role) {
                            newMemberRole = role
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("\(L10n.Team.roleHint(languageManager)): \(newMemberRole)")
                            .font(AppTypography.badge)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))
                }

                Spacer()

                Button {
                    addTeamMember()
                } label: {
                    Text(L10n.Team.addMember(languageManager))
                        .font(AppTypography.badge)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.brandPrimary))
                }
                .buttonStyle(.plain)
            }

            if teamMembers.isEmpty {
                Text(L10n.Team.empty(languageManager))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textMuted)
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(teamMembers.enumerated()), id: \.element.id) { index, member in
                        HStack(spacing: 10) {
                            Text(member.initials)
                                .font(AppTypography.badge)
                                .foregroundStyle(index % 2 == 0 ? AppColors.verifiedGreen : AppColors.amberDarkText)
                                .frame(width: 32, height: 32)
                                .background(
                                    Circle().fill(index % 2 == 0 ? AppColors.tealContainer : AppColors.amberSurfaceLight)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(member.displayLabel)
                                    .font(AppTypography.fieldLabel)
                                    .foregroundStyle(AppColors.textPrimary)
                                    .lineLimit(1)
                                if !member.name.isEmpty {
                                    Text(member.contact)
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                            }

                            Spacer()

                            Menu {
                                ForEach(TeamMember.allRoles, id: \.self) { role in
                                    Button(role) {
                                        teamMembers[index].role = role
                                    }
                                }
                            } label: {
                                Text(member.role)
                                    .font(AppTypography.badge)
                                    .foregroundStyle(AppColors.brandPrimary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(AppColors.purpleContainer.opacity(0.6)))
                            }

                            Button {
                                teamMembers.remove(at: index)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(AppColors.textMuted)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.inputBackground))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.inputBorder, lineWidth: 1))
    }

    private func addTeamMember() {
        guard canManageTeamMembers else { return }
        teamError = nil
        let trimmed = newMemberContact.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = TeamMember.normalizeContact(trimmed)
        guard !normalized.isEmpty else {
            teamError = L10n.Team.contactRequired(languageManager)
            return
        }
        if teamMembers.contains(where: { TeamMember.normalizeContact($0.contact) == normalized }) {
            teamError = L10n.Team.memberExists(languageManager)
            return
        }
        if let foundUser = searchedMemberUser,
           TeamMember.normalizeContact(foundUser.mobileNumber) == normalized || TeamMember.normalizeContact(trimmed) == normalized {
            teamMembers.append(
                TeamMember(
                    uid: foundUser.uid,
                    name: foundUser.fullName,
                    contact: normalized,
                    role: newMemberRole
                )
            )
        } else {
            teamMembers.append(TeamMember(contact: trimmed, role: newMemberRole))
        }
        newMemberContact = ""
        searchedMemberUser = nil
        memberSearchNotFound = false
    }

    private func searchMemberByMobile() async {
        guard canManageTeamMembers else { return }
        teamError = nil
        memberSearchNotFound = false
        searchedMemberUser = nil

        let normalized = TeamMember.normalizeContact(newMemberContact)
        let digitsOnly = normalized.filter(\.isNumber)
        guard digitsOnly.count >= 10 else {
            teamError = L10n.Team.invalidMobile(languageManager)
            return
        }

        isSearchingMember = true
        defer { isSearchingMember = false }

        do {
            if let user = try await FirebaseAuthRepository.shared.findUserByMobileNumber(digitsOnly) {
                searchedMemberUser = user
            } else {
                memberSearchNotFound = true
            }
        } catch {
            teamError = error.localizedDescription
        }
    }

    private var customTagsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L10n.Tags.sectionTitle(languageManager), systemImage: "tag.fill")
                .font(AppTypography.fieldLabel)
                .foregroundStyle(AppColors.textPrimary)

            Text(L10n.Tags.subtitle(languageManager))
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)

            HStack(spacing: 8) {
                TextField(
                    "",
                    text: $newTagText,
                    prompt: Text(L10n.Tags.inputHint(languageManager)).foregroundStyle(AppColors.textMuted)
                )
                .font(AppTypography.bodyInput)
                .submitLabel(.done)
                .onSubmit { addCustomTag() }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))

                Button {
                    addCustomTag()
                } label: {
                    Text(L10n.Tags.addBtn(languageManager))
                        .font(AppTypography.badge)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.brandAccent))
                }
                .buttonStyle(.plain)
            }

            if let tagError {
                Text(tagError)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.error)
            }

            if !customTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(customTags.enumerated()), id: \.offset) { index, tag in
                            HStack(spacing: 6) {
                                Text(tag)
                                    .font(AppTypography.badge)
                                    .foregroundStyle(AppColors.verifiedGreen)
                                Button {
                                    customTags.remove(at: index)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(AppColors.verifiedGreen)
                                }
                                .buttonStyle(.borderless)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(AppColors.tealContainer))
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.inputBackground))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.inputBorder, lineWidth: 1))
    }

    private func addCustomTag() {
        tagError = nil
        let trimmed = newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard customTags.count < 10 else {
            tagError = L10n.Tags.maxReached(languageManager)
            return
        }
        if customTags.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            newTagText = ""
            return
        }
        customTags.append(trimmed)
        newTagText = ""
    }

    private func submitBusiness() async {
        feedbackMessage = nil
        feedbackIsError = false

        guard case .authenticated(let user) = sessionStore.sessionState else {
            sessionStore.requireAuthentication()
            return
        }

        let phoneDigits = phone.filter(\.isNumber)
        guard phoneDigits.count >= 10 else {
            feedbackIsError = true
            feedbackMessage = L10n.EditProfile.invalidMobile(languageManager)
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        #if canImport(FirebaseFirestore)
        guard FirebaseManager.shared.isConfigured else {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
            return
        }

        let db = Firestore.firestore().collection(AppConfig.FirestoreCollections.businesses)
        let newBizId = "biz_\(UUID().uuidString.lowercased().prefix(8))"
        let docRef = db.document(existingBusiness?.id ?? newBizId)
        let businessId = docRef.documentID

        var uploadedIds: [String] = []
        if !selectedImages.isEmpty {
            do {
                uploadedIds = try await imageUploadService.uploadImages(
                    selectedImages,
                    type: "BUSINESS",
                    ownerId: businessId
                )
            } catch {
                feedbackIsError = true
                feedbackMessage = L10n.Common.genericError(languageManager)
                return
            }
        }

        let selectedCat = categories.first { $0.id == selectedCategoryId }
        let catName = selectedCat.map { L10n.Home.categoryName($0.nameKey, languageManager) } ?? selectedCategoryId
        let now = Int64(Date().timeIntervalSince1970 * 1000)

        let finalImageIds = existingImageIds + uploadedIds
        let finalPrimaryImageId: String = {
            if let coverIdx = selectedCoverNewIndex, uploadedIds.indices.contains(coverIdx) {
                return uploadedIds[coverIdx]
            }
            if !primaryImageId.isEmpty && finalImageIds.contains(primaryImageId) {
                return primaryImageId
            }
            return finalImageIds.first ?? ""
        }()

        do {
            if let existing = existingBusiness {
                let patch = Business.buildEditPatch(
                    name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    category: catName,
                    categoryId: selectedCategoryId,
                    subcategory: subcategory.trimmingCharacters(in: .whitespacesAndNewlines),
                    subcategoryId: selectedSubcategoryId,
                    description: descriptionText.trimmingCharacters(in: .whitespacesAndNewlines),
                    address: address.trimmingCharacters(in: .whitespacesAndNewlines),
                    districtId: selectedDistrictId,
                    cityId: selectedCityId,
                    latitude: latitude,
                    longitude: longitude,
                    phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
                    whatsapp: whatsapp.trimmingCharacters(in: .whitespacesAndNewlines),
                    timings: timings,
                    imageIds: finalImageIds,
                    primaryImageId: finalPrimaryImageId,
                    allowReviews: allowReviews,
                    teamMembers: teamMembers,
                    customTags: customTags,
                    includeTeamMembers: existing.isOwned(by: user.uid),
                    ownerName: existing.isOwned(by: user.uid) ? user.fullName : nil,
                    updatedAt: now
                )
                try await docRef.updateData(patch)
            } else {
                let payload = Business.buildCreatePayload(
                    businessId: businessId,
                    ownerId: user.uid,
                    ownerName: user.fullName,
                    name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    category: catName,
                    categoryId: selectedCategoryId,
                    subcategory: subcategory.trimmingCharacters(in: .whitespacesAndNewlines),
                    subcategoryId: selectedSubcategoryId,
                    description: descriptionText.trimmingCharacters(in: .whitespacesAndNewlines),
                    address: address.trimmingCharacters(in: .whitespacesAndNewlines),
                    districtId: selectedDistrictId,
                    cityId: selectedCityId,
                    latitude: latitude,
                    longitude: longitude,
                    phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
                    whatsapp: whatsapp.trimmingCharacters(in: .whitespacesAndNewlines),
                    timings: timings,
                    imageIds: finalImageIds,
                    primaryImageId: finalPrimaryImageId,
                    allowReviews: allowReviews,
                    teamMembers: teamMembers,
                    customTags: customTags,
                    updatedAt: now
                )
                try await docRef.setData(payload)
            }
            await FirebaseBusinessRepository.invalidateBusinessCaches(ownerId: user.uid, businessId: businessId)
            onSaved?()
            AppDelegate.syncUserTopics()
            feedbackMessage = L10n.Owner.submittedSuccess(languageManager)
            try? await Task.sleep(for: .seconds(1))
            dismiss()
        } catch {
            feedbackIsError = true
            feedbackMessage = L10n.Common.genericError(languageManager)
        }
        #else
        feedbackIsError = true
        feedbackMessage = L10n.Common.genericError(languageManager)
        #endif
    }
}
