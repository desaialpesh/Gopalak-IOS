import Foundation

struct OnboardingPage: Identifiable {
    let id: Int
    let imageName: String
    let imageBadgeKey: String
    let pillKeys: [String]
    let headlineKey: String
    let subtitleKey: String
    let descriptionKey: String

    static let allPages: [OnboardingPage] = [
        OnboardingPage(
            id: 0,
            imageName: "img_onboarding_discover",
            imageBadgeKey: "onboarding_1_image_badge",
            pillKeys: ["onboarding_1_pill_1", "onboarding_1_pill_2", "onboarding_1_pill_3"],
            headlineKey: "onboarding_1_headline",
            subtitleKey: "onboarding_1_subtitle",
            descriptionKey: "onboarding_1_desc"
        ),
        OnboardingPage(
            id: 1,
            imageName: "img_onboarding_connect",
            imageBadgeKey: "onboarding_2_image_badge",
            pillKeys: ["onboarding_2_pill_1", "onboarding_2_pill_2", "onboarding_2_pill_3"],
            headlineKey: "onboarding_2_headline",
            subtitleKey: "onboarding_2_subtitle",
            descriptionKey: "onboarding_2_desc"
        ),
        OnboardingPage(
            id: 2,
            imageName: "img_onboarding_grow",
            imageBadgeKey: "onboarding_3_image_badge",
            pillKeys: ["onboarding_3_pill_1", "onboarding_3_pill_2", "onboarding_3_pill_3"],
            headlineKey: "onboarding_3_headline",
            subtitleKey: "onboarding_3_subtitle",
            descriptionKey: "onboarding_3_desc"
        )
    ]
}
