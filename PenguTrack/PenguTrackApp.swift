import SwiftUI
import UserNotifications

@main
struct PenguTrackApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var habitsVM = HabitsViewModel()
    @StateObject private var penguinVM = PenguinViewModel()
    @StateObject private var notificationsVM = NotificationsViewModel()

    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegateApp
    
    var body: some Scene {
        WindowGroup {
            SplashView()
                .environmentObject(appState)
                .environmentObject(authVM)
                .environmentObject(habitsVM)
                .environmentObject(penguinVM)
                .environmentObject(notificationsVM)
        }
    }
}

// MARK: - Root View Routing

struct RootView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel

    init() {
        // Configure global navigation bar appearance to match icy theme
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor(IcyPalette.text)]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor(IcyPalette.text)]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        ZStack {
            if !appState.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else if !authVM.isAuthenticated {
                WelcomeView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
                    .onAppear {
                        // Recompute penguin state on launch based on today's progress
                        penguinVM.recompute(from: habitsVM.tasks)
                    }
            }
        }
        .animation(.easeInOut(duration: 0.45), value: appState.hasCompletedOnboarding)
        .animation(.easeInOut(duration: 0.45), value: authVM.isAuthenticated)
        .onChange(of: habitsVM.tasks) { newTasks in
            penguinVM.recompute(from: newTasks)
        }
        .preferredColorScheme(appState.resolvedColorScheme)
        .tint(IcyPalette.accent)
    }
}
