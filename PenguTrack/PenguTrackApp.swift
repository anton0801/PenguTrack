//
//  PenguTrackApp.swift
//  Pengu Track
//
//  A penguin-themed habit & routine tracker.
//  Care for your penguin = care for yourself.
//

import SwiftUI
import UserNotifications

@main
struct PenguTrackApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var habitsVM = HabitsViewModel()
    @StateObject private var penguinVM = PenguinViewModel()
    @StateObject private var notificationsVM = NotificationsViewModel()

    init() {
        // Configure global navigation bar appearance to match icy theme
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.titleTextAttributes = [.foregroundColor: UIColor(IcyPalette.text)]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor(IcyPalette.text)]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(authVM)
                .environmentObject(habitsVM)
                .environmentObject(penguinVM)
                .environmentObject(notificationsVM)
                .preferredColorScheme(appState.resolvedColorScheme)
                .tint(IcyPalette.accent)
        }
    }
}

// MARK: - Root View Routing

struct RootView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel

    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                SplashView()
                    .transition(.opacity)
            } else if !appState.hasCompletedOnboarding {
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
        .animation(.easeInOut(duration: 0.45), value: showSplash)
        .animation(.easeInOut(duration: 0.45), value: appState.hasCompletedOnboarding)
        .animation(.easeInOut(duration: 0.45), value: authVM.isAuthenticated)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation { showSplash = false }
            }
        }
        .onChange(of: habitsVM.tasks) { newTasks in
            penguinVM.recompute(from: newTasks)
        }
    }
}
