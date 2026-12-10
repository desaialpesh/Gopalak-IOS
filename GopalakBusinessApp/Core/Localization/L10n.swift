import Foundation

/// Type-safe localization keys backed by `Localizable.xcstrings`.
/// Views should always reference `L10n` rather than hardcoding user-facing strings.
enum L10n {
    private static func tr(_ key: String, _ languageManager: LanguageManager) -> String {
        languageManager.localized(key)
    }

    enum Common {
        static func appName(_ lm: LanguageManager) -> String { tr("app_name", lm) }
        static func ok(_ lm: LanguageManager) -> String { tr("action_ok", lm) }
        static func cancel(_ lm: LanguageManager) -> String { tr("action_cancel", lm) }
        static func selectLanguage(_ lm: LanguageManager) -> String { tr("dialog_select_language", lm) }
        static func genericError(_ lm: LanguageManager) -> String { tr("err_generic", lm) }
        static func noInternet(_ lm: LanguageManager) -> String { tr("err_no_internet", lm) }
        static func localized(_ key: String, _ lm: LanguageManager) -> String { tr(key, lm) }
    }

    enum Auth {
        static func subtitle(_ lm: LanguageManager) -> String { tr("auth_subtitle", lm) }
        static func login(_ lm: LanguageManager) -> String { tr("action_login", lm) }
        static func register(_ lm: LanguageManager) -> String { tr("action_register", lm) }
        static func continueAsGuest(_ lm: LanguageManager) -> String { tr("action_continue_guest", lm) }
        static func logout(_ lm: LanguageManager) -> String { tr("action_logout", lm) }
        static func signInOrRegister(_ lm: LanguageManager) -> String { tr("btn_sign_in_register", lm) }
        static func fullNameLabel(_ lm: LanguageManager) -> String { tr("label_full_name", lm) }
        static func emailLabel(_ lm: LanguageManager) -> String { tr("label_email", lm) }
        static func passwordLabel(_ lm: LanguageManager) -> String { tr("label_password", lm) }
        static func confirmPasswordLabel(_ lm: LanguageManager) -> String { tr("label_confirm_password", lm) }
        static func passwordHelper(_ lm: LanguageManager) -> String { tr("password_helper_text", lm) }
        static func toggleToRegister(_ lm: LanguageManager) -> String { tr("toggle_to_register", lm) }
        static func toggleToLogin(_ lm: LanguageManager) -> String { tr("toggle_to_login", lm) }
        static func registerHeader(_ lm: LanguageManager) -> String { tr("auth_register_header", lm) }
        static func registerSubheader(_ lm: LanguageManager) -> String { tr("auth_register_subheader", lm) }
        static func loginSubheader(_ lm: LanguageManager) -> String { tr("auth_login_subheader", lm) }
        static func orDivider(_ lm: LanguageManager) -> String { tr("auth_or_divider", lm) }
        static func trustBadge(_ lm: LanguageManager) -> String { tr("auth_trust_badge", lm) }
        static func trustCredit(_ lm: LanguageManager) -> String { tr("auth_trust_credit", lm) }
        static func forgot(_ lm: LanguageManager) -> String { tr("auth_label_forgot", lm) }
        static func placeholderFullName(_ lm: LanguageManager) -> String { tr("auth_placeholder_fullname", lm) }
        static func placeholderEmail(_ lm: LanguageManager) -> String { tr("auth_placeholder_email", lm) }
        static func placeholderPassword(_ lm: LanguageManager) -> String { tr("auth_placeholder_password", lm) }
        static func placeholderConfirmPassword(_ lm: LanguageManager) -> String { tr("auth_placeholder_confirm_password", lm) }
        static func langEn(_ lm: LanguageManager) -> String { tr("auth_lang_en", lm) }
        static func langGu(_ lm: LanguageManager) -> String { tr("auth_lang_gu", lm) }
        static func privacyNotice(_ lm: LanguageManager) -> String { tr("auth_privacy_notice", lm) }
        static func forgotPasswordTitle(_ lm: LanguageManager) -> String { tr("forgot_password_title", lm) }
        static func forgotPasswordMessage(_ lm: LanguageManager) -> String { tr("forgot_password_message", lm) }
        static func sendResetLink(_ lm: LanguageManager) -> String { tr("action_send_reset_link", lm) }
        static func forgotPasswordSuccess(_ email: String, _ lm: LanguageManager) -> String {
            String(format: tr("forgot_password_success", lm), email)
        }
        static func welcomeUser(_ name: String, _ lm: LanguageManager) -> String {
            String(format: tr("welcome_user", lm), name)
        }
        static func guestVisitor(_ lm: LanguageManager) -> String { tr("title_guest_visitor", lm) }
        static func browsingWithoutLogin(_ lm: LanguageManager) -> String { tr("sub_browsing_without_login", lm) }
        static func phase1ShellSubtitle(_ lm: LanguageManager) -> String { tr("phase1_shell_subtitle", lm) }

        // Validation & Error Strings
        static func enterNameError(_ lm: LanguageManager) -> String { tr("err_auth_enter_name", lm) }
        static func invalidEmailError(_ lm: LanguageManager) -> String { tr("err_auth_invalid_email", lm) }
        static func shortPasswordError(_ lm: LanguageManager) -> String { tr("err_auth_short_password", lm) }
        static func passwordMismatchError(_ lm: LanguageManager) -> String { tr("err_auth_password_mismatch", lm) }
        static func invalidCredentialsError(_ lm: LanguageManager) -> String { tr("err_auth_invalid_credentials", lm) }
        static func emailInUseError(_ lm: LanguageManager) -> String { tr("err_auth_email_in_use", lm) }
        static func accountDeletedError(_ lm: LanguageManager) -> String { tr("err_auth_account_deleted", lm) }
    }

    enum Nav {
        static func home(_ lm: LanguageManager) -> String { tr("nav_home", lm) }
        static func feed(_ lm: LanguageManager) -> String { tr("nav_feed", lm) }
        static func map(_ lm: LanguageManager) -> String { tr("nav_map", lm) }
        static func profile(_ lm: LanguageManager) -> String { tr("nav_profile", lm) }
    }

    enum Onboarding {
        static func next(_ lm: LanguageManager) -> String { tr("onboarding_action_next", lm) }
        static func start(_ lm: LanguageManager) -> String { tr("onboarding_action_start", lm) }
        static func swipeHint(_ lm: LanguageManager) -> String { tr("onboarding_swipe_hint", lm) }
        static func loginCue(_ lm: LanguageManager) -> String { tr("onboarding_3_login_cue", lm) }
        static func footerCredit(_ lm: LanguageManager) -> String { tr("onboarding_footer_credit", lm) }
        static func localized(_ key: String, _ lm: LanguageManager) -> String { tr(key, lm) }
    }

    enum Home {
        static func officialTag(_ lm: LanguageManager) -> String { tr("label_official_tag", lm) }
        static func networkTagline(_ lm: LanguageManager) -> String { tr("tagline_porbandar_network", lm) }
        static func searchPlaceholder(_ lm: LanguageManager) -> String { tr("hint_home_search", lm) }
        static func browseCategories(_ lm: LanguageManager) -> String { tr("title_browse_categories", lm) }
        static func businessesNearYou(_ lm: LanguageManager) -> String { tr("title_businesses_near_you", lm) }
        static func featuredDeesa(_ lm: LanguageManager) -> String { tr("home_featured_deesa", lm) }
        static func noBusinesses(_ lm: LanguageManager) -> String { tr("home_no_businesses", lm) }
        static func allCategories(_ lm: LanguageManager) -> String { tr("cat_all", lm) }
        static func categoryName(_ key: String, _ lm: LanguageManager) -> String { tr(key, lm) }
        static func kmAway(_ km: Double, _ lm: LanguageManager) -> String {
            String(format: tr("home_km_away", lm), km)
        }
        static func allCities(_ lm: LanguageManager) -> String { tr("home_all_cities", lm) }
        static func clearFilters(_ lm: LanguageManager) -> String { tr("home_clear_filters", lm) }
    }

    enum Promo {
        static func formattedTitle(_ title: String, _ price: String, _ lm: LanguageManager) -> String {
            String(format: tr("fmt_promo_title", lm), title, price)
        }
        static func defaultSubtext(_ lm: LanguageManager) -> String { tr("promo_subtext_default", lm) }
        static func sheetTitle(_ lm: LanguageManager) -> String { tr("promo_sheet_title", lm) }
        static func sheetSubtitle(_ lm: LanguageManager) -> String { tr("promo_sheet_subtitle", lm) }
    }

    enum Detail {
        static func statusApproved(_ lm: LanguageManager) -> String { tr("status_approved_business", lm) }
        static func statusPending(_ lm: LanguageManager) -> String { tr("status_pending_approval", lm) }
        static func statusRejected(_ lm: LanguageManager) -> String { tr("status_rejected", lm) }
        static func categorySub(_ cat: String, _ sub: String, _ lm: LanguageManager) -> String {
            String(format: tr("label_cat_sub_format", lm), cat, sub)
        }
        static func address(_ addr: String, _ city: String, _ lm: LanguageManager) -> String {
            String(format: tr("label_address_fmt", lm), addr, city)
        }
        static func phone(_ value: String, _ lm: LanguageManager) -> String {
            String(format: tr("label_phone_fmt", lm), value)
        }
        static func whatsapp(_ value: String, _ lm: LanguageManager) -> String {
            String(format: tr("label_whatsapp_fmt", lm), value)
        }
        static func hours(_ value: String, _ lm: LanguageManager) -> String {
            String(format: tr("label_hours_fmt", lm), value)
        }
        static func callShop(_ lm: LanguageManager) -> String { tr("btn_call_shop", lm) }
        static func whatsappBtn(_ lm: LanguageManager) -> String { tr("btn_whatsapp", lm) }
        static func share(_ lm: LanguageManager) -> String { tr("btn_share", lm) }
        static func aboutHighlights(_ lm: LanguageManager) -> String { tr("title_about_business_highlights", lm) }
        static func hoursNotSpecified(_ lm: LanguageManager) -> String { tr("detail_hours_na", lm) }
        static func save(_ lm: LanguageManager) -> String { tr("detail_save", lm) }
        static func saved(_ lm: LanguageManager) -> String { tr("detail_saved", lm) }
    }

    enum Profile {
        static func activeUser(_ lm: LanguageManager) -> String { tr("label_active_user", lm) }
        static func customer(_ lm: LanguageManager) -> String { tr("label_customer", lm) }
        static func accountStatus(_ lm: LanguageManager) -> String { tr("label_account_status", lm) }
        static func statusActiveVerified(_ lm: LanguageManager) -> String { tr("status_active_verified", lm) }
        static func languageSetting(_ lm: LanguageManager) -> String { tr("profile_language_setting", lm) }
        static func myBusiness(_ name: String, _ lm: LanguageManager) -> String {
            String(format: tr("profile_my_business", lm), name)
        }
        static func tapMyBusiness(_ lm: LanguageManager) -> String { tr("profile_tap_my_business", lm) }
        static func savedBusinesses(_ lm: LanguageManager) -> String { tr("profile_saved_businesses", lm) }
        static func noSavedBusinesses(_ lm: LanguageManager) -> String { tr("profile_no_saved", lm) }
    }

    enum Map {
        static func title(_ lm: LanguageManager) -> String { tr("map_title", lm) }
    }

    enum Feed {
        static func title(_ lm: LanguageManager) -> String { tr("feed_title", lm) }
        static func empty(_ lm: LanguageManager) -> String { tr("feed_empty", lm) }
        static func createPost(_ lm: LanguageManager) -> String { tr("feed_create_post", lm) }
        static func postPlaceholder(_ lm: LanguageManager) -> String { tr("feed_post_placeholder", lm) }
        static func publishBtn(_ lm: LanguageManager) -> String { tr("feed_publish_btn", lm) }
        static func commentsTitle(_ lm: LanguageManager) -> String { tr("feed_comments_title", lm) }
        static func commentPlaceholder(_ lm: LanguageManager) -> String { tr("feed_comment_placeholder", lm) }
        static func postStats(_ lm: LanguageManager) -> String { tr("feed_post_stats", lm) }
        static func views(_ lm: LanguageManager) -> String { tr("feed_views", lm) }
        static func likes(_ lm: LanguageManager) -> String { tr("feed_likes", lm) }
        static func comments(_ lm: LanguageManager) -> String { tr("feed_comments", lm) }
        static func shares(_ lm: LanguageManager) -> String { tr("feed_shares", lm) }
        static func productTitleHint(_ lm: LanguageManager) -> String { tr("feed_product_title_hint", lm) }
    }

    enum EditProfile {
        static func title(_ lm: LanguageManager) -> String { tr("title_edit_profile", lm) }
        static func button(_ lm: LanguageManager) -> String { tr("btn_edit_profile", lm) }
        static func desc(_ lm: LanguageManager) -> String { tr("sub_edit_profile_desc", lm) }
        static func mobileLabel(_ lm: LanguageManager) -> String { tr("label_mobile_number", lm) }
        static func mobileHint(_ lm: LanguageManager) -> String { tr("hint_mobile_number", lm) }
        static func whatsappLabel(_ lm: LanguageManager) -> String { tr("label_whatsapp_number", lm) }
        static func whatsappHint(_ lm: LanguageManager) -> String { tr("hint_whatsapp_number", lm) }
        static func differentWhatsapp(_ lm: LanguageManager) -> String { tr("cb_different_whatsapp", lm) }
        static func save(_ lm: LanguageManager) -> String { tr("btn_save_profile", lm) }
        static func savedToast(_ lm: LanguageManager) -> String { tr("toast_profile_updated_success", lm) }
        static func nameRequired(_ lm: LanguageManager) -> String { tr("err_name_required", lm) }
        static func invalidMobile(_ lm: LanguageManager) -> String { tr("err_invalid_mobile", lm) }
        static func invalidWhatsapp(_ lm: LanguageManager) -> String { tr("err_invalid_whatsapp", lm) }
        static func deleteAccount(_ lm: LanguageManager) -> String { tr("profile_delete_account", lm) }
        static func deleteConfirm(_ lm: LanguageManager) -> String { tr("delete_account_confirm", lm) }
    }

    enum Support {
        static func aboutHelp(_ lm: LanguageManager) -> String { tr("profile_about_help", lm) }
        static func privacyPolicy(_ lm: LanguageManager) -> String { tr("profile_privacy_policy", lm) }
        static func privacyBody(_ lm: LanguageManager) -> String { tr("privacy_body", lm) }
        static func submitTitle(_ lm: LanguageManager) -> String { tr("support_submit_title", lm) }
        static func subject(_ lm: LanguageManager) -> String { tr("support_subject", lm) }
        static func description(_ lm: LanguageManager) -> String { tr("support_description", lm) }
        static func submitBtn(_ lm: LanguageManager) -> String { tr("support_submit_btn", lm) }
        static func submittedMsg(_ lm: LanguageManager) -> String { tr("support_submitted_msg", lm) }
    }

    enum Owner {
        static func registerBusiness(_ lm: LanguageManager) -> String { tr("title_register_business", lm) }
        static func registerSubtitle(_ lm: LanguageManager) -> String { tr("subtitle_register_business", lm) }
        static func shopName(_ lm: LanguageManager) -> String { tr("hint_shop_business_name", lm) }
        static func selectCategory(_ lm: LanguageManager) -> String { tr("hint_select_category", lm) }
        static func subcategory(_ lm: LanguageManager) -> String { tr("hint_subcategory_specialty", lm) }
        static func address(_ lm: LanguageManager) -> String { tr("hint_street_address", lm) }
        static func city(_ lm: LanguageManager) -> String { tr("hint_city", lm) }
        static func phone(_ lm: LanguageManager) -> String { tr("hint_phone_number", lm) }
        static func whatsapp(_ lm: LanguageManager) -> String { tr("hint_whatsapp", lm) }
        static func hours(_ lm: LanguageManager) -> String { tr("hint_opening_hours", lm) }
        static func priceRange(_ lm: LanguageManager) -> String { tr("hint_price_range", lm) }
        static func description(_ lm: LanguageManager) -> String { tr("hint_description_highlights", lm) }
        static func submitBtn(_ lm: LanguageManager) -> String { tr("btn_submit_business_listing", lm) }
        static func submittedSuccess(_ lm: LanguageManager) -> String { tr("add_business_success", lm) }
        static func pickLocation(_ lm: LanguageManager) -> String { tr("owner_pick_location", lm) }
        static func locationSelected(_ lm: LanguageManager) -> String { tr("owner_location_selected", lm) }
        static func addPhotos(_ lm: LanguageManager) -> String { tr("owner_add_photos", lm) }
        static func selectDistrict(_ lm: LanguageManager) -> String { tr("owner_select_district", lm) }
        static func selectCity(_ lm: LanguageManager) -> String { tr("owner_select_city", lm) }
        static func editBusiness(_ lm: LanguageManager) -> String { tr("owner_edit_business", lm) }
    }

    enum QR {
        static func shopTitle(_ lm: LanguageManager) -> String { tr("title_shop_business_qr_code", lm) }
        static func shopSubtitle(_ lm: LanguageManager) -> String { tr("subtitle_shop_business_qr_code", lm) }
        static func scannerTitle(_ lm: LanguageManager) -> String { tr("title_scanner_qr", lm) }
        static func scannerSubtitle(_ lm: LanguageManager) -> String { tr("subtitle_scanner_qr", lm) }
        static func shareQR(_ lm: LanguageManager) -> String { tr("qr_share_btn", lm) }
        static func selectFromGallery(_ lm: LanguageManager) -> String { tr("btn_select_qr_image", lm) }
    }

    enum Notifications {
        static func title(_ lm: LanguageManager) -> String { tr("notifications_title", lm) }
        static func empty(_ lm: LanguageManager) -> String { tr("notifications_empty", lm) }
    }
}
