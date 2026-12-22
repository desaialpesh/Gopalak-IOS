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
        static func save(_ lm: LanguageManager) -> String { tr("btn_save", lm) }
        static func cancel(_ lm: LanguageManager) -> String { tr("action_cancel", lm) }
        static func updateTitle(_ lm: LanguageManager) -> String { tr("update_available_title", lm) }
        static func updateMessage(_ lm: LanguageManager) -> String { tr("update_available_message", lm) }
        static func updateNow(_ lm: LanguageManager) -> String { tr("action_update_now", lm) }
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
        static func viewAll(_ lm: LanguageManager) -> String { tr("home_view_all", lm) }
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
        static func directions(_ lm: LanguageManager) -> String { tr("detail_directions", lm) }
        static func aboutHighlights(_ lm: LanguageManager) -> String { tr("title_about_business_highlights", lm) }
        static func hoursNotSpecified(_ lm: LanguageManager) -> String { tr("detail_hours_na", lm) }
        static func save(_ lm: LanguageManager) -> String { tr("btn_save", lm) }
        static func saved(_ lm: LanguageManager) -> String { tr("detail_saved", lm) }
        static func managedBy(_ names: String, _ lm: LanguageManager) -> String {
            String(format: tr("fmt_managed_by", lm), names)
        }
        static func viewOnMap(_ lm: LanguageManager) -> String { tr("detail_view_on_map", lm) }
        static func copyAddress(_ lm: LanguageManager) -> String { tr("detail_copy_address", lm) }
        static func addressCopied(_ lm: LanguageManager) -> String { tr("detail_address_copied", lm) }
        static func photosTitle(_ lm: LanguageManager) -> String { tr("detail_photos_title", lm) }
        static func writeReview(_ lm: LanguageManager) -> String { tr("detail_write_review", lm) }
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
        static func businessOwnersServices(_ lm: LanguageManager) -> String { tr("title_business_owners_services", lm) }
        static func registerBusinessDesc(_ lm: LanguageManager) -> String { tr("sub_register_business_desc", lm) }
        static func editBusiness(_ lm: LanguageManager) -> String { tr("btn_edit_business", lm) }
        static func editBusinessDesc(_ lm: LanguageManager) -> String { tr("sub_edit_business_desc", lm) }
        static func allowNumberSearch(_ lm: LanguageManager) -> String { tr("profile_allow_number_search", lm) }
        static func allowNumberSearchDesc(_ lm: LanguageManager) -> String { tr("profile_allow_number_search_desc", lm) }
        static func myBusinessSection(_ lm: LanguageManager) -> String { tr("profile_my_business_section", lm) }
        static func managePosts(_ lm: LanguageManager) -> String { tr("btn_manage_posts", lm) }
        static func managePostsSub(_ lm: LanguageManager) -> String { tr("profile_manage_posts_sub", lm) }
        static func applyLoan(_ lm: LanguageManager) -> String { tr("title_apply_business_loan", lm) }
        static func applyLoanDesc(_ lm: LanguageManager) -> String { tr("sub_apply_loan_desc", lm) }
        static func registerInvestor(_ lm: LanguageManager) -> String { tr("title_register_as_investor", lm) }
        static func registerInvestorDesc(_ lm: LanguageManager) -> String { tr("sub_register_investor_desc", lm) }
        static func investorPrompt(_ lm: LanguageManager) -> String { tr("profile_investor_prompt", lm) }
        static func investorHint(_ lm: LanguageManager) -> String { tr("profile_investor_hint", lm) }
        static func sendWhatsApp(_ lm: LanguageManager) -> String { tr("profile_send_whatsapp", lm) }
        static func guestOwnerPromo(_ lm: LanguageManager) -> String { tr("profile_guest_owner_promo", lm) }
    }

    enum Map {
        static func title(_ lm: LanguageManager) -> String { tr("map_title", lm) }
        static func viewProfile(_ lm: LanguageManager) -> String { tr("map_view_profile", lm) }
        static func zoomIn(_ lm: LanguageManager) -> String { tr("cd_zoom_in", lm) }
        static func zoomOut(_ lm: LanguageManager) -> String { tr("cd_zoom_out", lm) }
    }

    enum Feed {
        static func title(_ lm: LanguageManager) -> String { tr("feed_title", lm) }
        static func empty(_ lm: LanguageManager) -> String { tr("feed_empty", lm) }
        static func createPost(_ lm: LanguageManager) -> String { tr("feed_create_post", lm) }
        static func postPlaceholder(_ lm: LanguageManager) -> String { tr("feed_post_placeholder", lm) }
        static func publishBtn(_ lm: LanguageManager) -> String { tr("feed_publish_btn", lm) }
        static func commentsTitle(_ lm: LanguageManager) -> String { tr("feed_comments", lm) }
        static func commentPlaceholder(_ lm: LanguageManager) -> String { tr("feed_comment_placeholder", lm) }
        static func postStats(_ lm: LanguageManager) -> String { tr("feed_post_stats", lm) }
        static func views(_ lm: LanguageManager) -> String { tr("feed_views", lm) }
        static func likes(_ lm: LanguageManager) -> String { tr("feed_likes", lm) }
        static func comments(_ lm: LanguageManager) -> String { tr("feed_comments", lm) }
        static func shares(_ lm: LanguageManager) -> String { tr("feed_shares", lm) }
        static func authorBadge(_ lm: LanguageManager) -> String { tr("feed_author_badge", lm) }
        static func productTitleHint(_ lm: LanguageManager) -> String { tr("feed_product_title_hint", lm) }
        static func catOffer(_ lm: LanguageManager) -> String { tr("post_cat_offer", lm) }
        static func catProduct(_ lm: LanguageManager) -> String { tr("post_cat_product", lm) }
        static func catUpdate(_ lm: LanguageManager) -> String { tr("post_cat_update", lm) }
        static func catAnnouncement(_ lm: LanguageManager) -> String { tr("create_post_intent_announcement", lm) }
        static func catTimings(_ lm: LanguageManager) -> String { tr("create_post_intent_timings", lm) }
        static func filterAll(_ lm: LanguageManager) -> String { tr("feed_filter_all", lm) }
        static func filterOffers(_ lm: LanguageManager) -> String { tr("feed_filter_offers", lm) }
        static func filterStock(_ lm: LanguageManager) -> String { tr("feed_filter_stock", lm) }
        static func filterAnnouncements(_ lm: LanguageManager) -> String { tr("feed_filter_announcements", lm) }
        static func filterTimings(_ lm: LanguageManager) -> String { tr("feed_filter_timings", lm) }
        static func whatsappOrderToggle(_ lm: LanguageManager) -> String { tr("feed_whatsapp_order_toggle", lm) }
        static func productTitleRequired(_ lm: LanguageManager) -> String { tr("feed_product_title_required", lm) }
        static func editPost(_ lm: LanguageManager) -> String { tr("feed_edit_post", lm) }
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
        static func privacyHeroTitle(_ lm: LanguageManager) -> String { tr("privacy_hero_title", lm) }
        static func privacyEffectiveDate(_ lm: LanguageManager) -> String { tr("privacy_effective_date", lm) }
        static func privacyIntroBody(_ lm: LanguageManager) -> String { tr("privacy_intro_body", lm) }
        static func privacyActionsTitle(_ lm: LanguageManager) -> String { tr("privacy_actions_title", lm) }
        static func privacyOpenOnline(_ lm: LanguageManager) -> String { tr("btn_privacy_open_online", lm) }
        static func privacyContactBtn(_ lm: LanguageManager) -> String { tr("btn_privacy_contact", lm) }
        static func privacyEmailSubject(_ lm: LanguageManager) -> String { tr("privacy_email_subject", lm) }
        static func termsHeroTitle(_ lm: LanguageManager) -> String { tr("label_terms", lm) }
        static func termsEffectiveDate(_ lm: LanguageManager) -> String { tr("privacy_effective_date", lm) }
        static func termsIntroBody(_ lm: LanguageManager) -> String { tr("terms_intro_body", lm) }
        static func termsActionsTitle(_ lm: LanguageManager) -> String { tr("terms_actions_title", lm) }
        static func termsOpenOnlineBtn(_ lm: LanguageManager) -> String { tr("btn_terms_open_online", lm) }
        static func termsContactBtn(_ lm: LanguageManager) -> String { tr("btn_terms_contact", lm) }
        static func privacyBody(_ lm: LanguageManager) -> String { tr("privacy_body", lm) }
        static func submitTitle(_ lm: LanguageManager) -> String { tr("support_submit_title", lm) }
        static func subject(_ lm: LanguageManager) -> String { tr("support_subject", lm) }
        static func description(_ lm: LanguageManager) -> String { tr("support_description", lm) }
        static func submitBtn(_ lm: LanguageManager) -> String { tr("support_submit_btn", lm) }
        static func submittedMsg(_ lm: LanguageManager) -> String { tr("support_submitted_msg", lm) }
        static func termsTitle(_ lm: LanguageManager) -> String { tr("label_terms", lm) }
        static func termsSubtitle(_ lm: LanguageManager) -> String { tr("sub_terms_conditions", lm) }
        static func termsBody(_ lm: LanguageManager) -> String { tr("terms_body", lm) }
        static func termsOpenOnline(_ lm: LanguageManager) -> String { tr("terms_open_online", lm) }
        static func termsContactSupport(_ lm: LanguageManager) -> String { tr("terms_contact_support", lm) }
        static func termsEmailSubject(_ lm: LanguageManager) -> String { tr("terms_email_subject", lm) }
        static func typeBug(_ lm: LanguageManager) -> String { tr("ticket_type_bug", lm) }
        static func typeFeature(_ lm: LanguageManager) -> String { tr("ticket_type_feature", lm) }
        static func typeListing(_ lm: LanguageManager) -> String { tr("ticket_type_listing", lm) }
        static func typeOther(_ lm: LanguageManager) -> String { tr("mod_reason_other", lm) }
    }

    enum About {
        static func title(_ lm: LanguageManager) -> String { tr("title_about_help", lm) }
        static func brandingUpper(_ lm: LanguageManager) -> String { tr("app_branding_upper", lm) }
        static func officialAppBadge(_ lm: LanguageManager) -> String { tr("badge_official_app", lm) }
        static func pasturesProsperity(_ lm: LanguageManager) -> String { tr("tagline_pastures_prosperity", lm) }
        static func communityMotto(_ lm: LanguageManager) -> String { tr("tagline_community_motto", lm) }
        static func aboutUsTitle(_ lm: LanguageManager) -> String { tr("title_about_us", lm) }
        static func aboutUsMission(_ lm: LanguageManager) -> String { tr("sub_about_us_mission", lm) }
        static func communityVisionBadge(_ lm: LanguageManager) -> String { tr("badge_community_vision", lm) }
        static func aboutUsP1(_ lm: LanguageManager) -> String { tr("desc_about_us_p1", lm) }
        static func aboutUsP2(_ lm: LanguageManager) -> String { tr("desc_about_us_p2", lm) }
        static func coreFeaturesTitle(_ lm: LanguageManager) -> String { tr("title_core_features", lm) }
        static func sixToolsBadge(_ lm: LanguageManager) -> String { tr("badge_six_tools", lm) }
        static func helpSupportTitle(_ lm: LanguageManager) -> String { tr("title_help_support", lm) }
        static func helpSupportSub(_ lm: LanguageManager) -> String { tr("sub_help_support", lm) }
        static func activeServiceBadge(_ lm: LanguageManager) -> String { tr("badge_active_service", lm) }
        static func whatsappTitle(_ lm: LanguageManager) -> String { tr("support_whatsapp_title", lm) }
        static func whatsappSub(_ lm: LanguageManager) -> String { tr("support_whatsapp_sub", lm) }
        static func chatBtn(_ lm: LanguageManager) -> String { tr("btn_chat", lm) }
        static func callTitle(_ lm: LanguageManager) -> String { tr("support_call_title", lm) }
        static func callSub(_ lm: LanguageManager) -> String { tr("support_call_sub", lm) }
        static func callNowBtn(_ lm: LanguageManager) -> String { tr("btn_call_now", lm) }
        static func emailTitle(_ lm: LanguageManager) -> String { tr("support_email_title", lm) }
        static func emailSub(_ lm: LanguageManager) -> String { tr("support_email_sub", lm) }
        static func emailBtn(_ lm: LanguageManager) -> String { tr("btn_email", lm) }
        static func submitTicketTitle(_ lm: LanguageManager) -> String { tr("title_submit_ticket", lm) }
        static func signInSupportToast(_ lm: LanguageManager) -> String { tr("toast_sign_in_support", lm) }
        static func ticketSubmitted(_ id: String, _ lm: LanguageManager) -> String {
            String(format: tr("toast_ticket_submitted", lm), id)
        }
        static func currentTicketsTitle(_ lm: LanguageManager) -> String { tr("title_current_support_bugs", lm) }
        static func emptyTickets(_ lm: LanguageManager) -> String { tr("empty_support_tickets", lm) }
        static func teamCreditsTitle(_ lm: LanguageManager) -> String { tr("title_team_credits", lm) }
        static func appVersion(_ version: String, _ lm: LanguageManager) -> String {
            String(format: tr("fmt_app_version", lm), version)
        }
        static func checkUpdatesBtn(_ lm: LanguageManager) -> String { tr("btn_check_updates", lm) }
        static func copyrightFooter(_ lm: LanguageManager) -> String { tr("copyright_footer", lm) }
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
        static func whatsapp(_ lm: LanguageManager) -> String { tr("btn_whatsapp", lm) }
        static func hours(_ lm: LanguageManager) -> String { tr("hint_opening_hours", lm) }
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
        static func sharePoster(_ lm: LanguageManager) -> String { tr("qr_poster_share", lm) }
        static func savedToGallery(_ lm: LanguageManager) -> String { tr("toast_qr_saved_gallery", lm) }
        static func saveFailed(_ lm: LanguageManager) -> String { tr("toast_qr_save_failed", lm) }
    }

    enum Notifications {
        static func title(_ lm: LanguageManager) -> String { tr("notifications_title", lm) }
        static func empty(_ lm: LanguageManager) -> String { tr("notifications_empty", lm) }
    }

    enum Moderation {
        static func reportTitle(_ lm: LanguageManager) -> String { tr("mod_report_title", lm) }
        static func subtitle(_ lm: LanguageManager) -> String { tr("mod_report_subtitle", lm) }
        static func whyReporting(_ lm: LanguageManager) -> String { tr("mod_why_reporting", lm) }
        static func reasonLabel(_ reason: ReportReason, _ lm: LanguageManager) -> String {
            switch reason {
            case .spam: return tr("mod_reason_spam", lm)
            case .inappropriate: return tr("mod_reason_inappropriate", lm)
            case .fraud: return tr("mod_reason_fraud", lm)
            case .harassment: return tr("mod_reason_harassment", lm)
            case .other: return tr("mod_reason_other", lm)
            }
        }
        static func additionalDetails(_ lm: LanguageManager) -> String { tr("mod_additional_details", lm) }
        static func detailsPlaceholder(_ lm: LanguageManager) -> String { tr("mod_details_placeholder", lm) }
        static func blockAccountTitle(_ lm: LanguageManager) -> String { tr("mod_block_account_title", lm) }
        static func blockAccountSubtitle(_ lm: LanguageManager) -> String { tr("mod_block_account_subtitle", lm) }
        static func submitReport(_ lm: LanguageManager) -> String { tr("mod_submit_report", lm) }
        static func typePost(_ lm: LanguageManager) -> String { tr("mod_type_post", lm) }
        static func typeComment(_ lm: LanguageManager) -> String { tr("mod_type_comment", lm) }
        static func typeBusiness(_ lm: LanguageManager) -> String { tr("mod_type_business", lm) }
        static func typeReview(_ lm: LanguageManager) -> String { tr("detail_write_review", lm) }
        static func reportSubmittedTitle(_ lm: LanguageManager) -> String { tr("mod_report_submitted_title", lm) }
        static func reportSubmittedMessage(_ lm: LanguageManager) -> String { tr("mod_report_submitted_message", lm) }
        static func blockedAccountsTitle(_ lm: LanguageManager) -> String { tr("mod_blocked_accounts_title", lm) }
        static func blockedInfoBanner(_ lm: LanguageManager) -> String { tr("mod_blocked_info_banner", lm) }
        static func noBlockedTitle(_ lm: LanguageManager) -> String { tr("mod_no_blocked_title", lm) }
        static func noBlockedSubtitle(_ lm: LanguageManager) -> String { tr("mod_no_blocked_subtitle", lm) }
        static func accountTypeBusiness(_ lm: LanguageManager) -> String { tr("mod_account_type_business", lm) }
        static func accountTypeUser(_ lm: LanguageManager) -> String { tr("mod_account_type_user", lm) }
        static func unblock(_ lm: LanguageManager) -> String { tr("mod_unblock", lm) }
        static func accountUnblocked(_ lm: LanguageManager) -> String { tr("mod_account_unblocked", lm) }
        static func blockedFooterNote(_ lm: LanguageManager) -> String { tr("mod_blocked_footer_note", lm) }
    }

    enum Reviews {
        static func manageTitle(_ lm: LanguageManager) -> String { tr("rev_manage_title", lm) }
        static func allowReviewsTitle(_ lm: LanguageManager) -> String { tr("rev_allow_reviews_title", lm) }
        static func emptyManage(_ lm: LanguageManager) -> String { tr("rev_empty_manage", lm) }
        static func replyTitle(_ lm: LanguageManager) -> String { tr("rev_reply_title", lm) }
        static func replyHint(_ lm: LanguageManager) -> String { tr("rev_reply_hint", lm) }
        static func editReply(_ lm: LanguageManager) -> String { tr("rev_edit_reply", lm) }
        static func removeTitle(_ lm: LanguageManager) -> String { tr("rev_remove_title", lm) }
        static func removeAction(_ lm: LanguageManager) -> String { tr("rev_remove_action", lm) }
        static func removeConfirm(_ lm: LanguageManager) -> String { tr("rev_remove_confirm", lm) }
        static func totalLabel(_ count: Int, _ lm: LanguageManager) -> String {
            String(format: tr("rev_count_label_fmt", lm), count)
        }
        static func statTotal(_ lm: LanguageManager) -> String { tr("rev_stat_total", lm) }
        static func statNeedsReply(_ lm: LanguageManager) -> String { tr("rev_stat_needs_reply", lm) }
        static func statReplied(_ lm: LanguageManager) -> String { tr("rev_filter_replied", lm) }
        static func statFiveStar(_ lm: LanguageManager) -> String { tr("rev_filter_five_star", lm) }
        static func searchHint(_ lm: LanguageManager) -> String { tr("rev_search_hint", lm) }
        static func filterAll(_ lm: LanguageManager) -> String { tr("rev_filter_all", lm) }
        static func filterReplied(_ lm: LanguageManager) -> String { tr("rev_filter_replied", lm) }
        static func filterFiveStar(_ lm: LanguageManager) -> String { tr("rev_filter_five_star", lm) }
        static func filterLow(_ lm: LanguageManager) -> String { tr("rev_filter_low", lm) }
        static func sortNewest(_ lm: LanguageManager) -> String { tr("rev_sort_newest", lm) }
        static func sortOldest(_ lm: LanguageManager) -> String { tr("rev_sort_oldest", lm) }
        static func sortHighest(_ lm: LanguageManager) -> String { tr("rev_sort_highest", lm) }
        static func sortLowest(_ lm: LanguageManager) -> String { tr("rev_sort_lowest", lm) }
        static func sortNeedsReply(_ lm: LanguageManager) -> String { tr("rev_sort_needs_reply", lm) }
        static func ownerReplyFormat(_ reply: String, _ lm: LanguageManager) -> String {
            String(format: tr("rev_owner_reply_fmt", lm), reply)
        }
        static func toastEnabled(_ lm: LanguageManager) -> String { tr("rev_toast_enabled", lm) }
        static func toastDisabled(_ lm: LanguageManager) -> String { tr("rev_toast_disabled", lm) }
        static func sectionTitle(_ lm: LanguageManager) -> String { tr("rev_section_title", lm) }
        static func countLabel(_ count: Int, _ lm: LanguageManager) -> String {
            String(format: tr("rev_count_label_fmt", lm), count)
        }
        static func ratePrompt(_ lm: LanguageManager) -> String { tr("rev_rate_prompt", lm) }
        static func commentHint(_ lm: LanguageManager) -> String { tr("rev_comment_hint", lm) }
        static func submitBtn(_ lm: LanguageManager) -> String { tr("rev_submit_btn", lm) }
        static func emptyCustomer(_ lm: LanguageManager) -> String { tr("rev_empty_customer", lm) }
        static func commentRequired(_ lm: LanguageManager) -> String { tr("rev_comment_required", lm) }
        static func toastSubmitted(_ lm: LanguageManager) -> String { tr("rev_toast_submitted", lm) }
        static func summaryLine(_ count: Int, _ rating: Double, _ lm: LanguageManager) -> String {
            String(format: tr("rev_summary_line_fmt", lm), count, rating)
        }
        static func noReviewsYet(_ lm: LanguageManager) -> String { tr("rev_no_reviews_yet", lm) }
    }

    enum Timings {
        static func sectionTitle(_ lm: LanguageManager) -> String { tr("label_office_store_timings", lm) }
        static func monFri(_ lm: LanguageManager) -> String { tr("day_mon_fri", lm) }
        static func saturday(_ lm: LanguageManager) -> String { tr("day_saturday", lm) }
        static func sunday(_ lm: LanguageManager) -> String { tr("day_sunday", lm) }
        static func closed(_ lm: LanguageManager) -> String { tr("label_closed", lm) }
    }

    enum Team {
        static func sectionTitle(_ lm: LanguageManager) -> String { tr("title_team_member_access", lm) }
        static func subtitle(_ lm: LanguageManager) -> String { tr("sub_team_member_access", lm) }
        static func empty(_ lm: LanguageManager) -> String { tr("empty_team_members", lm) }
        static func contactHint(_ lm: LanguageManager) -> String { tr("hint_team_member_contact", lm) }
        static func roleHint(_ lm: LanguageManager) -> String { tr("hint_team_member_role", lm) }
        static func contactRequired(_ lm: LanguageManager) -> String { tr("err_team_contact_required", lm) }
        static func memberExists(_ lm: LanguageManager) -> String { tr("err_team_member_exists", lm) }
        static func addMember(_ lm: LanguageManager) -> String { tr("btn_add_member", lm) }
        static func roleOwner(_ lm: LanguageManager) -> String { tr("role_owner", lm) }
        static func searchBtn(_ lm: LanguageManager) -> String { tr("btn_search_member", lm) }
        static func userNotFound(_ lm: LanguageManager) -> String { tr("err_team_user_not_found", lm) }
        static func invalidMobile(_ lm: LanguageManager) -> String { tr("err_team_invalid_mobile", lm) }
    }

    enum Tags {
        static func sectionTitle(_ lm: LanguageManager) -> String { tr("title_specialties_tags", lm) }
        static func subtitle(_ lm: LanguageManager) -> String { tr("sub_specialties_tags", lm) }
        static func inputHint(_ lm: LanguageManager) -> String { tr("hint_add_specialty_tag", lm) }
        static func addBtn(_ lm: LanguageManager) -> String { tr("btn_add_tag", lm) }
        static func maxReached(_ lm: LanguageManager) -> String { tr("toast_max_tags_reached", lm) }
    }
}
