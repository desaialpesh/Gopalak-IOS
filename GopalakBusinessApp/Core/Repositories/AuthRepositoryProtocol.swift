import Foundation

enum AuthError: Error, Sendable {
    case invalidCredentials
    case emailAlreadyInUse
    case networkUnavailable
    case accountDeleted
    case serviceUnavailable
    case unknown
}

protocol AuthRepositoryProtocol: Sendable {
    var isUserLoggedIn: Bool { get }
    func currentUser() -> User?
    func fetchCurrentUserProfile() async -> User?
    func login(email: String, password: String) async throws -> User
    func register(fullName: String, email: String, password: String) async throws -> User
    func sendPasswordReset(email: String) async throws
    func updateUserProfile(_ user: User) async throws -> User
    func deleteAccount(password: String) async throws
    func logout()
}

extension AuthRepositoryProtocol {
    func fetchCurrentUserProfile() async -> User? { nil }
}
