import SwiftUI

/// Hides the bottom TabBar and PromoBanner on pushed full-screen detail/form views,
/// matching Android's separate Activity navigation behavior.
private struct HideBottomChromeModifier: ViewModifier {
    @Environment(AppSessionStore.self) private var sessionStore

    func body(content: Content) -> some View {
        content
            .toolbar(.hidden, for: .tabBar)
            .onAppear {
                sessionStore.isBottomChromeHidden = true
            }
            .onDisappear {
                sessionStore.isBottomChromeHidden = false
            }
    }
}

extension View {
    func hideBottomChrome() -> some View {
        modifier(HideBottomChromeModifier())
    }
}
