import SwiftUI

struct SavedBusinessesView: View {
    @Environment(LanguageManager.self) private var languageManager
    @State private var bookmarkStore = BookmarkStore()
    @State private var savedBusinesses: [Business] = []
    @State private var isLoading = false

    private let repository = FirebaseBusinessRepository()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                if isLoading {
                    ProgressView()
                        .padding(.vertical, 32)
                } else if savedBusinesses.isEmpty {
                    AppCard {
                        VStack(spacing: 10) {
                            Image(systemName: "bookmark")
                                .font(.system(size: 32))
                                .foregroundStyle(AppColors.textMuted)
                            Text(L10n.Profile.noSavedBusinesses(languageManager))
                                .font(AppTypography.subheader)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                } else {
                    ForEach(savedBusinesses) { business in
                        NavigationLink {
                            BusinessDetailView(business: business)
                        } label: {
                            AppCard {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(business.name)
                                        .font(AppTypography.sectionTitle)
                                        .foregroundStyle(AppColors.textPrimary)
                                    if !business.category.isEmpty {
                                        Text(business.category)
                                            .font(AppTypography.badge)
                                            .foregroundStyle(AppColors.brandPrimary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(AppColors.bgApp.ignoresSafeArea())
        .navigationTitle(L10n.Profile.savedBusinesses(languageManager))
        .navigationBarTitleDisplayMode(.inline)
        .hideBottomChrome()
        .task {
            await loadSaved()
        }
    }

    private func loadSaved() async {
        let ids = bookmarkStore.savedIds
        guard !ids.isEmpty else {
            savedBusinesses = []
            return
        }
        isLoading = true
        defer { isLoading = false }
        let all = (try? await repository.fetchApprovedBusinesses()) ?? []
        savedBusinesses = all.filter { ids.contains($0.id) }
    }
}
