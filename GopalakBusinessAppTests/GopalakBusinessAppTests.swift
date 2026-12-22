import XCTest
import MapKit
import CoreLocation
@testable import GopalakBusinessApp

@MainActor
final class GopalakBusinessAppTests: XCTestCase {

    func testCategoryRepositoryHasExpectedCategories() {
        let categories = CategoryRepository.shared.categories
        XCTAssertGreaterThanOrEqual(categories.count, 20)
        XCTAssertTrue(categories.allSatisfy { !$0.id.isEmpty && !$0.nameKey.isEmpty })
    }

    func testGujaratLocationRepositoryHas33Districts() {
        let districts = GujaratLocationRepository.shared.districts
        XCTAssertEqual(districts.count, 33)
        XCTAssertNotNil(GujaratLocationRepository.shared.district(for: GujaratLocationRepository.defaultDistrictId))
    }

    func testDeepLinkParserExtractsBusinessId() {
        XCTAssertEqual(DeepLinkParser.businessId(from: "gopalakbiz://business/biz_123"), "biz_123")
        XCTAssertEqual(
            DeepLinkParser.businessId(from: "https://gopalak-business-app-prod.web.app/business?id=biz_456"),
            "biz_456"
        )
        XCTAssertEqual(DeepLinkParser.businessId(from: "biz_789"), "biz_789")
    }

    func testTeamMemberNormalizationAndSync() {
        XCTAssertEqual(TeamMember.normalizeContact("  Test.User@Example.COM "), "test.user@example.com")
        XCTAssertEqual(TeamMember.normalizeContact("+91 98765-43210"), "9876543210")

        let members = [
            TeamMember(contact: "Owner@Example.com", role: TeamMember.roleManager),
            TeamMember(contact: "+91 98765 43210", role: TeamMember.roleEditor),
            TeamMember(contact: "owner@example.com", role: TeamMember.roleViewer)
        ]
        XCTAssertEqual(TeamMember.syncMemberContacts(from: members), ["owner@example.com", "9876543210"])
    }

    func testBusinessTimingsDefaultsAndSummary() {
        let timings = BusinessTimings()
        XCTAssertFalse(timings.monFriClosed)
        XCTAssertFalse(timings.satClosed)
        XCTAssertTrue(timings.sunClosed)
        let summary = timings.toDisplaySummary()
        XCTAssertTrue(summary.contains("Mon–Fri: 9:00 AM – 7:00 PM"))
        XCTAssertTrue(summary.contains("Sun: Closed"))
    }

    func testBusinessReviewDecodingAndInitials() throws {
        let json = """
        {
          "reviewId": "rev_1",
          "businessId": "biz_1",
          "userId": "u_1",
          "userName": "Alpesh Desai",
          "rating": 4.5,
          "comment": "Great service"
        }
        """.data(using: .utf8)!
        let review = try JSONDecoder().decode(BusinessReview.self, from: json)
        XCTAssertEqual(review.initials, "AD")
        XCTAssertEqual(review.ownerReply, "")
        XCTAssertEqual(review.rating, 4.5)
    }

    func testBusinessRolePermissionsAndBackwardCompatibleDecoding() throws {
        let json = """
        {
          "id": "biz_1",
          "ownerId": "owner_1",
          "name": "Test Shop",
          "teamMembers": [
            { "id": "tm_1", "contact": "mgr@test.com", "role": "Manager" },
            { "id": "tm_2", "contact": "9876543210", "role": "Editor" },
            { "id": "tm_3", "contact": "view@test.com", "role": "Viewer" }
          ]
        }
        """.data(using: .utf8)!
        let biz = try JSONDecoder().decode(Business.self, from: json)
        XCTAssertTrue(biz.allowReviews)
        XCTAssertEqual(biz.customTags, [])
        XCTAssertTrue(biz.canEdit(uid: "owner_1", email: "", phone: ""))
        XCTAssertTrue(biz.canEdit(uid: "u_2", email: "MGR@test.com", phone: ""))
        XCTAssertTrue(biz.canModerateReviews(uid: "u_2", email: "mgr@test.com", phone: ""))
        XCTAssertTrue(biz.canEdit(uid: "u_3", email: "", phone: "+91 9876543210"))
        XCTAssertFalse(biz.canModerateReviews(uid: "u_3", email: "", phone: "9876543210"))
        XCTAssertFalse(biz.canEdit(uid: "u_4", email: "view@test.com", phone: ""))
    }

    func testModerationStoreBlockAndUnblock() {
        let store = ModerationStore()
        let testId = "unit_test_blocked_\(UUID().uuidString)"
        store.blockAccount(id: testId, type: .user, displayName: "Blocked User")
        XCTAssertTrue(store.isBlocked(userId: testId))
        store.unblockAccount(id: testId)
        XCTAssertFalse(store.isBlocked(userId: testId))
    }

    func testRichTextHelperBasicHtmlAndEntities() {
        let html = "<p><b>Fresh</b> &amp; <i>Pure</i> Milk</p><ul><li>Morning</li><li>Evening</li></ul>"
        let plain = RichTextHelper.plainText(from: html)
        XCTAssertTrue(plain.contains("Fresh & Pure Milk"))
        XCTAssertTrue(plain.contains("• Morning"))
        XCTAssertTrue(plain.contains("• Evening"))
    }

    func testRichTextHelperAttributedFormatting() {
        let html = "<b>Bold</b> and <i>Italic</i>"
        let attributed = RichTextHelper.attributedString(from: html)
        XCTAssertEqual(String(attributed.characters), "Bold and Italic")
        let runs = Array(attributed.runs)
        XCTAssertEqual(runs.first?.inlinePresentationIntent, .stronglyEmphasized)
        XCTAssertEqual(runs.last?.inlinePresentationIntent, .emphasized)

        let literalLessThan = RichTextHelper.attributedString(from: "Price < 500")
        XCTAssertEqual(String(literalLessThan.characters), "Price < 500")
    }

    func testQRPosterGenerationDimensions() {
        let poster = QRCodeGenerator.generateBusinessPoster(
            businessId: "biz_123",
            businessName: "Gopalak Dairy",
            categoryDisplay: "Dairy",
            cityDisplay: "Anand"
        )
        XCTAssertNotNil(poster)
        XCTAssertEqual(poster?.size.width, 1364)
        XCTAssertEqual(poster?.size.height, 2048)
    }

    func testMapZoomControlsAdjustedRegionClamping() {
        let base = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 24.25, longitude: 72.19),
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )
        let zoomedIn = MapZoomControls.adjustedRegion(base, factor: 0.5)
        XCTAssertEqual(zoomedIn.span.latitudeDelta, 0.05, accuracy: 0.0001)

        let zoomedOut = MapZoomControls.adjustedRegion(base, factor: 2.0)
        XCTAssertEqual(zoomedOut.span.latitudeDelta, 0.2, accuracy: 0.0001)

        let minClamped = MapZoomControls.adjustedRegion(base, factor: 0.0001)
        XCTAssertEqual(minClamped.span.latitudeDelta, 0.002, accuracy: 0.0001)

        let maxClamped = MapZoomControls.adjustedRegion(base, factor: 1000.0)
        XCTAssertEqual(maxClamped.span.latitudeDelta, 60.0, accuracy: 0.0001)
    }

    func testAppUpdatePolicyEvaluation() {
        XCTAssertEqual(
            AppUpdateService.evaluateUpdate(
                currentVersion: "1.1",
                minimumVersion: "1.1",
                latestVersion: "1.1",
                forceUpdate: false
            ),
            .upToDate
        )
        XCTAssertEqual(
            AppUpdateService.evaluateUpdate(
                currentVersion: "1.1",
                minimumVersion: "1.1",
                latestVersion: "1.2",
                forceUpdate: false
            ),
            .optional(storeVersion: "1.2")
        )
        XCTAssertEqual(
            AppUpdateService.evaluateUpdate(
                currentVersion: "1.0",
                minimumVersion: "1.1",
                latestVersion: "1.2",
                forceUpdate: false
            ),
            .mandatory(storeVersion: "1.2")
        )
        XCTAssertEqual(
            AppUpdateService.evaluateUpdate(
                currentVersion: "1.1",
                minimumVersion: "1.0",
                latestVersion: "1.2",
                forceUpdate: true
            ),
            .mandatory(storeVersion: "1.2")
        )
    }

    func testFCMTopicNameSanitization() {
        XCTAssertEqual(AppDelegate.topicName(prefix: "user_", id: "abc_123-XYZ"), "user_abc_123-XYZ")
        XCTAssertEqual(AppDelegate.topicName(prefix: "business_", id: "biz/123?foo=bar"), "business_biz123foobar")
    }

    func testDeepLinkParserHostFallbackAndWebLink() {
        XCTAssertEqual(DeepLinkParser.businessId(from: "gopalakbiz://business/biz_074bee40"), "biz_074bee40")
        XCTAssertEqual(DeepLinkParser.businessId(from: "gopalakbiz://biz_074bee40"), "biz_074bee40")
        XCTAssertEqual(DeepLinkParser.businessId(from: "https://gopalak-business-app-prod.web.app/business/biz_074bee40"), "biz_074bee40")
        XCTAssertEqual(DeepLinkParser.businessId(from: "gopalakbiz://business?id=biz_074bee40"), "biz_074bee40")
    }

    func testBusinessCreateAndEditPayloadPreservesOwnership() {
        let members = [TeamMember(contact: "mgr@test.com", role: TeamMember.roleManager)]
        let create = Business.buildCreatePayload(
            businessId: "biz_12345678",
            ownerId: "owner_1",
            name: "Gopalak Dairy",
            category: "Dairy",
            categoryId: "dairy",
            subcategory: "Milk",
            subcategoryId: "milk",
            description: "Fresh milk",
            address: "Main Road",
            districtId: "banaskantha",
            cityId: "deesa",
            latitude: 24.25,
            longitude: 72.19,
            phone: "9876543210",
            whatsapp: "9876543210",
            timings: BusinessTimings(),
            priceRange: "₹100",
            imageIds: ["img1"],
            primaryImageId: "img1",
            allowReviews: true,
            teamMembers: members,
            customTags: ["milk"],
            updatedAt: 1000
        )
        XCTAssertEqual(create["id"] as? String, "biz_12345678")
        XCTAssertEqual(create["ownerId"] as? String, "owner_1")
        XCTAssertEqual(create["status"] as? String, Business.statusPending)
        XCTAssertNotNil(create["teamMembers"])
        XCTAssertNotNil(create["memberContacts"])

        let teamEdit = Business.buildEditPatch(
            name: "Gopalak Dairy Updated",
            category: "Dairy",
            categoryId: "dairy",
            subcategory: "Milk",
            subcategoryId: "milk",
            description: "Fresh milk",
            address: "New Road",
            districtId: "banaskantha",
            cityId: "deesa",
            latitude: 24.25,
            longitude: 72.19,
            phone: "9876543210",
            whatsapp: "9876543210",
            timings: BusinessTimings(),
            priceRange: "₹100",
            imageIds: ["img1"],
            primaryImageId: "img1",
            allowReviews: true,
            teamMembers: members,
            customTags: ["milk"],
            includeTeamMembers: false,
            updatedAt: 2000
        )
        XCTAssertNil(teamEdit["id"])
        XCTAssertNil(teamEdit["ownerId"])
        XCTAssertNil(teamEdit["status"])
        XCTAssertNil(teamEdit["isFeatured"])
        XCTAssertNil(teamEdit["viewsCount"])
        XCTAssertNil(teamEdit["rating"])
        XCTAssertNil(teamEdit["reviewsCount"])
        XCTAssertNil(teamEdit["teamMembers"])
        XCTAssertNil(teamEdit["memberContacts"])
        XCTAssertEqual(teamEdit["address"] as? String, "New Road")

        let ownerEdit = Business.buildEditPatch(
            name: "Gopalak Dairy Updated",
            category: "Dairy",
            categoryId: "dairy",
            subcategory: "Milk",
            subcategoryId: "milk",
            description: "Fresh milk",
            address: "New Road",
            districtId: "banaskantha",
            cityId: "deesa",
            latitude: 24.25,
            longitude: 72.19,
            phone: "9876543210",
            whatsapp: "9876543210",
            timings: BusinessTimings(),
            priceRange: "₹100",
            imageIds: ["img1"],
            primaryImageId: "img1",
            allowReviews: true,
            teamMembers: members,
            customTags: ["milk"],
            includeTeamMembers: true,
            updatedAt: 2000
        )
        XCTAssertNil(ownerEdit["ownerId"])
        XCTAssertNotNil(ownerEdit["teamMembers"])
        XCTAssertNotNil(ownerEdit["memberContacts"])
    }

    func testUserProfilePatchPreservesServerFields() {
        let patch = User.buildProfilePatch(
            fullName: "Alpesh Desai",
            mobileNumber: "9876543210",
            whatsappNumber: "9876543210",
            profilePhoto: "img_profile_1",
            updatedAt: 5000
        )
        XCTAssertEqual(patch["fullName"] as? String, "Alpesh Desai")
        XCTAssertEqual(patch["mobileNumber"] as? String, "9876543210")
        XCTAssertEqual(patch["whatsappNumber"] as? String, "9876543210")
        XCTAssertEqual(patch["profilePhoto"] as? String, "img_profile_1")
        XCTAssertEqual(patch["updatedAt"] as? Int64, 5000)
        XCTAssertNil(patch["fcmToken"])
        XCTAssertNil(patch["createdAt"])
        XCTAssertNil(patch["status"])
        XCTAssertNil(patch["deletedAt"])
    }

    func testUserDeletedStatusHelper() {
        XCTAssertTrue(User.isDeletedStatus("DELETED"))
        XCTAssertTrue(User.isDeletedStatus(" deleted "))
        XCTAssertFalse(User.isDeletedStatus("ACTIVE"))
        XCTAssertFalse(User.isDeletedStatus(""))
        XCTAssertFalse(User.isDeletedStatus(nil))
    }

    func testBusinessOwnerOnlyTeamManagementAndPublicNameMasking() throws {
        let json = """
        {
          "id": "biz_team",
          "ownerId": "owner_1",
          "name": "Gopalak",
          "teamMembers": [
            { "id": "tm_uid", "uid": "uid_mgr", "name": "", "contact": "secret@test.com", "role": "Manager" },
            { "id": "tm_ed", "name": "Ravi", "contact": "9876543210", "role": "Editor" }
          ]
        }
        """.data(using: .utf8)!
        let biz = try JSONDecoder().decode(Business.self, from: json)

        XCTAssertTrue(biz.canManageTeam(uid: "owner_1"))
        XCTAssertFalse(biz.canManageTeam(uid: "uid_mgr"))
        XCTAssertFalse(biz.canManageTeam(uid: "editor_uid"))

        XCTAssertTrue(biz.canEdit(uid: "uid_mgr", email: "", phone: ""))
        XCTAssertTrue(biz.canModerateReviews(uid: "uid_mgr", email: "", phone: ""))

        XCTAssertTrue(biz.canEdit(uid: "editor_uid", email: "", phone: "9876543210"))
        XCTAssertFalse(biz.canModerateReviews(uid: "editor_uid", email: "", phone: "9876543210"))

        XCTAssertEqual(biz.teamMembers[0].publicDisplayName, "Manager")
        XCTAssertEqual(biz.teamMembers[1].publicDisplayName, "Ravi")
    }

    func testImageUploadResponseDecodingAndroidAndLegacy() throws {
        let androidJSON = """
        {
          "images": [
            { "id": "img_ok_1", "success": true },
            { "id": "img_fail", "success": false },
            { "id": "img_ok_2", "success": true }
          ]
        }
        """.data(using: .utf8)!
        XCTAssertEqual(try ImageUploadService.decodeSuccessfulIds(from: androidJSON), ["img_ok_1", "img_ok_2"])

        let legacyJSON = """
        { "imageIds": ["legacy_1"] }
        """.data(using: .utf8)!
        XCTAssertEqual(try ImageUploadService.decodeSuccessfulIds(from: legacyJSON), ["legacy_1"])

        let failedJSON = """
        { "images": [{ "id": "x", "success": false }], "error": "Too large" }
        """.data(using: .utf8)!
        XCTAssertThrowsError(try ImageUploadService.decodeSuccessfulIds(from: failedJSON))
    }

    func testBusinessScopedPostAuthorshipForMultipleTeams() throws {
        let bizA = try JSONDecoder().decode(Business.self, from: """
        {
          "id": "biz_A", "ownerId": "user_A", "name": "Business A",
          "teamMembers": [{ "id": "tm_1", "uid": "user_B", "contact": "b@test.com", "role": "Editor" }]
        }
        """.data(using: .utf8)!)
        let bizB = try JSONDecoder().decode(Business.self, from: """
        { "id": "biz_B", "ownerId": "user_A", "name": "Business B", "teamMembers": [] }
        """.data(using: .utf8)!)
        let bizC = try JSONDecoder().decode(Business.self, from: """
        { "id": "biz_C", "ownerId": "user_B", "name": "Business C", "teamMembers": [] }
        """.data(using: .utf8)!)

        let editableForUserA: Set<String> = Set([bizA, bizB, bizC].filter { $0.canEdit(uid: "user_A", email: "", phone: "") }.map(\.id))
        let editableForUserB: Set<String> = Set([bizA, bizB, bizC].filter { $0.canEdit(uid: "user_B", email: "", phone: "") }.map(\.id))

        let postOnAByB = FeedPostItem(
            id: "p1", authorBusinessId: "biz_A", authorBusinessName: "Business A", authorBusinessLogo: "",
            authorOwnerId: "user_B", htmlContent: "Hi", imageUrl: "", imageIds: [],
            likesCount: 0, commentsCount: 0, sharesCount: 0, viewsCount: 0,
            postCategory: "offer", productTitle: "", whatsappOrderEnabled: false, timestamp: 1, status: "ACTIVE"
        )
        let postOnBByA = FeedPostItem(
            id: "p2", authorBusinessId: "biz_B", authorBusinessName: "Business B", authorBusinessLogo: "",
            authorOwnerId: "user_A", htmlContent: "Hi", imageUrl: "", imageIds: [],
            likesCount: 0, commentsCount: 0, sharesCount: 0, viewsCount: 0,
            postCategory: "offer", productTitle: "", whatsappOrderEnabled: false, timestamp: 1, status: "ACTIVE"
        )

        // Both User A and User B are authors on Business A
        XCTAssertTrue(postOnAByB.isAuthorizedAuthor(uid: "user_A", editableBusinessIds: editableForUserA))
        XCTAssertTrue(postOnAByB.isAuthorizedAuthor(uid: "user_B", editableBusinessIds: editableForUserB))
        // Only User A is author on Business B (User B is NOT)
        XCTAssertTrue(postOnBByA.isAuthorizedAuthor(uid: "user_A", editableBusinessIds: editableForUserA))
        XCTAssertFalse(postOnBByA.isAuthorizedAuthor(uid: "user_B", editableBusinessIds: editableForUserB))
    }

    func testHomeViewModelFeaturedCityRanking() throws {
        let regularNear = try JSONDecoder().decode(Business.self, from: """
        { "id": "b1", "name": "Near", "cityId": "anand", "latitude": 22.56, "longitude": 72.95, "isFeatured": false }
        """.data(using: .utf8)!)
        let featuredAnand = try JSONDecoder().decode(Business.self, from: """
        { "id": "b2", "name": "Feat Anand", "cityId": "anand", "latitude": 22.57, "longitude": 72.96, "isFeatured": true }
        """.data(using: .utf8)!)
        let featuredDeesa = try JSONDecoder().decode(Business.self, from: """
        { "id": "b3", "name": "Feat Deesa", "cityId": "deesa", "latitude": 24.25, "longitude": 72.19, "isFeatured": true }
        """.data(using: .utf8)!)

        let rankedWithLocation = HomeViewModel.rankBusinesses(
            [regularNear, featuredDeesa, featuredAnand],
            coordinate: CLLocationCoordinate2D(latitude: 22.56, longitude: 72.95)
        )
        XCTAssertEqual(rankedWithLocation.map(\.id), ["b2", "b1", "b3"])

        let rankedNoLocation = HomeViewModel.rankBusinesses([regularNear, featuredAnand, featuredDeesa], coordinate: nil)
        XCTAssertEqual(rankedNoLocation.first?.id, "b3")
    }

    func testBusinessVisibilityAndDeepLinkValidation() throws {
        let deletedBiz = try JSONDecoder().decode(Business.self, from: """
        { "id": "b_del", "ownerId": "owner_1", "status": "DELETED" }
        """.data(using: .utf8)!)
        XCTAssertFalse(deletedBiz.isViewableBy(uid: "owner_1", email: "", phone: ""))
        XCTAssertFalse(deletedBiz.isViewableBy(uid: nil, email: nil, phone: nil))

        let pendingBiz = try JSONDecoder().decode(Business.self, from: """
        {
          "id": "b_pend", "ownerId": "owner_1", "status": "pending",
          "teamMembers": [{ "id": "tm_1", "uid": "tm_uid", "contact": "tm@test.com", "role": "Editor" }]
        }
        """.data(using: .utf8)!)
        XCTAssertFalse(pendingBiz.isViewableBy(uid: nil, email: nil, phone: nil))
        XCTAssertFalse(pendingBiz.isViewableBy(uid: "random_user", email: "", phone: ""))
        XCTAssertTrue(pendingBiz.isViewableBy(uid: "owner_1", email: "", phone: ""))
        XCTAssertTrue(pendingBiz.isViewableBy(uid: "tm_uid", email: "", phone: ""))

        XCTAssertNil(DeepLinkParser.businessId(from: "https://evil.com/not-a-business"))
        XCTAssertNil(DeepLinkParser.businessId(from: "../users/abc"))
        XCTAssertNil(DeepLinkParser.businessId(from: "hello world"))
        XCTAssertEqual(DeepLinkParser.businessId(from: "biz_074bee40"), "biz_074bee40")
    }

    func testBusinessZeroReviewDefaultRating() throws {
        let decoded = try JSONDecoder().decode(Business.self, from: """
        { "id": "b_new", "name": "New Biz" }
        """.data(using: .utf8)!)
        XCTAssertEqual(decoded.rating, 0.0)
        XCTAssertEqual(decoded.reviewsCount, 0)

        let payload = Business.buildCreatePayload(
            businessId: "biz_1",
            ownerId: "u_1",
            name: "New Biz",
            category: "Dairy",
            categoryId: "dairy",
            subcategory: "Milk",
            subcategoryId: "milk",
            description: "Fresh",
            address: "Road",
            districtId: "banaskantha",
            cityId: "deesa",
            latitude: 0,
            longitude: 0,
            phone: "9876543210",
            whatsapp: "9876543210",
            timings: BusinessTimings(),
            priceRange: "",
            imageIds: [],
            primaryImageId: "",
            allowReviews: true,
            teamMembers: [],
            customTags: [],
            updatedAt: 1000
        )
        XCTAssertEqual(payload["rating"] as? Double, 0.0)
    }
}
