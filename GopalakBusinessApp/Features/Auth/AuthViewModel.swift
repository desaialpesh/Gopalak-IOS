import Foundation
import Observation

/// ViewModel for `AuthView` matching Android `AuthViewModel.java`.
@Observable
final class AuthViewModel {
    var isRegisterMode: Bool = false
    var fullName: String = ""
    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""

    var isLoading: Bool = false
    var errorMessage: String? = nil
    var infoMessage: String? = nil

    var showForgotPasswordAlert: Bool = false
    var forgotPasswordEmail: String = ""

    private let authRepository: AuthRepositoryProtocol

    init(authRepository: AuthRepositoryProtocol = FirebaseAuthRepository()) {
        self.authRepository = authRepository
    }

    func toggleAuthMode() {
        isRegisterMode.toggle()
        errorMessage = nil
        infoMessage = nil
    }

    func openForgotPassword() {
        forgotPasswordEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        showForgotPasswordAlert = true
    }

    func submit(languageManager: LanguageManager, sessionStore: AppSessionStore) async {
        errorMessage = nil
        infoMessage = nil

        let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        if isRegisterMode && trimmedName.isEmpty {
            errorMessage = L10n.Auth.enterNameError(languageManager)
            return
        }

        guard isValidEmail(trimmedEmail) else {
            errorMessage = L10n.Auth.invalidEmailError(languageManager)
            return
        }

        guard password.count >= 6 else {
            errorMessage = L10n.Auth.shortPasswordError(languageManager)
            return
        }

        if isRegisterMode && password != confirmPassword {
            errorMessage = L10n.Auth.passwordMismatchError(languageManager)
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let user: User
            if isRegisterMode {
                user = try await authRepository.register(
                    fullName: trimmedName,
                    email: trimmedEmail,
                    password: password
                )
            } else {
                user = try await authRepository.login(
                    email: trimmedEmail,
                    password: password
                )
            }
            sessionStore.setAuthenticated(user)
        } catch let authError as AuthError {
            errorMessage = mapError(authError, languageManager: languageManager)
        } catch {
            errorMessage = L10n.Common.genericError(languageManager)
        }
    }

    func sendPasswordReset(languageManager: LanguageManager) async {
        errorMessage = nil
        infoMessage = nil

        let trimmedEmail = forgotPasswordEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidEmail(trimmedEmail) else {
            errorMessage = L10n.Auth.invalidEmailError(languageManager)
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await authRepository.sendPasswordReset(email: trimmedEmail)
            infoMessage = L10n.Auth.forgotPasswordSuccess(trimmedEmail, languageManager)
        } catch let authError as AuthError {
            errorMessage = mapError(authError, languageManager: languageManager)
        } catch {
            errorMessage = L10n.Common.genericError(languageManager)
        }
    }

    // MARK: - Helpers

    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
    }

    private func mapError(_ error: AuthError, languageManager: LanguageManager) -> String {
        switch error {
        case .invalidCredentials:
            return L10n.Auth.invalidCredentialsError(languageManager)
        case .emailAlreadyInUse:
            return L10n.Auth.emailInUseError(languageManager)
        case .networkUnavailable:
            return L10n.Common.noInternet(languageManager)
        case .accountDeleted:
            return L10n.Auth.accountDeletedError(languageManager)
        case .serviceUnavailable, .unknown:
            return L10n.Common.genericError(languageManager)
        }
    }
}
