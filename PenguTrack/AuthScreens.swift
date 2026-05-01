//
//  AuthScreens.swift
//  Pengu Track
//

import SwiftUI

// MARK: - Welcome

struct WelcomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var showLogin = false
    @State private var showRegister = false
    @State private var penguinAppear = false

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(colors: [IcyPalette.icy, IcyPalette.blue, IcyPalette.pure],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                SnowfallView().opacity(0.45).allowsHitTesting(false)

                VStack(spacing: 24) {
                    Spacer()

                    PenguinView(mood: .happy, stage: .junior, size: 200)
                        .scaleEffect(penguinAppear ? 1 : 0.6)
                        .opacity(penguinAppear ? 1 : 0)
                        .animation(.spring(response: 0.7, dampingFraction: 0.65).delay(0.1), value: penguinAppear)

                    VStack(spacing: 10) {
                        Text("Welcome to Pengu Track")
                            .font(IcyFont.display(28, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                            .multilineTextAlignment(.center)
                        Text("Build daily habits while caring for your penguin.")
                            .font(IcyFont.body(15))
                            .foregroundColor(IcyPalette.muted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    Spacer()

                    VStack(spacing: 12) {
                        NavigationLink(destination: LoginView(), isActive: $showLogin) { EmptyView() }
                        NavigationLink(destination: RegisterView(), isActive: $showRegister) { EmptyView() }

                        Button("Log In") { showLogin = true }
                            .buttonStyle(IcyPrimaryButtonStyle(icon: "arrow.right.circle.fill"))

                        Button("Sign Up") { showRegister = true }
                            .buttonStyle(IcySecondaryButtonStyle())

                        // Demo + Guest row
                        HStack(spacing: 12) {
                            Button {
                                authVM.loginAsDemo()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "snowflake")
                                    Text("Try Demo Account")
                                }
                                .font(IcyFont.body(15, weight: .semibold))
                                .foregroundColor(IcyPalette.deepAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(IcyPalette.pure.opacity(0.7))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(IcyPalette.deepAccent.opacity(0.4), lineWidth: 1)
                                )
                                .cornerRadius(16)
                            }

                            Button {
                                authVM.continueAsGuest()
                            } label: {
                                Text("Guest")
                                    .font(IcyFont.body(15, weight: .semibold))
                                    .foregroundColor(IcyPalette.muted)
                                    .frame(width: 100)
                                    .padding(.vertical, 14)
                                    .background(IcyPalette.pure.opacity(0.5))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(IcyPalette.line, lineWidth: 1)
                                    )
                                    .cornerRadius(16)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
            .onAppear { penguinAppear = true }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Login

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showError: Bool = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [IcyPalette.icy, IcyPalette.pure],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            SnowfallView().opacity(0.35).allowsHitTesting(false)

            ScrollView {
                VStack(spacing: 22) {
                    PenguinView(mood: .normal, stage: .junior, size: 130)
                        .padding(.top, 8)

                    VStack(spacing: 4) {
                        Text("Welcome back")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Text("Your penguin missed you.")
                            .font(IcyFont.body(14))
                            .foregroundColor(IcyPalette.muted)
                    }

                    IcyCard {
                        VStack(spacing: 14) {
                            IcyTextField(title: "Email", placeholder: "you@example.com",
                                         text: $email, icon: "envelope.fill",
                                         keyboardType: .emailAddress)
                            IcyTextField(title: "Password", placeholder: "••••••••",
                                         text: $password, icon: "lock.fill", isSecure: true)

                            if showError, let err = authVM.lastError {
                                Text(err)
                                    .font(IcyFont.body(13, weight: .medium))
                                    .foregroundColor(IcyPalette.danger)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button("Log In") {
                                let ok = authVM.login(email: email, password: password)
                                if !ok { showError = true }
                            }
                            .buttonStyle(IcyPrimaryButtonStyle())

                            Button {
                                authVM.loginAsDemo()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "snowflake")
                                    Text("Use Demo Account")
                                }
                            }
                            .buttonStyle(IcySecondaryButtonStyle())

                            Text("Demo: demo@pengu.app / demo1234")
                                .font(IcyFont.body(11))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)

                    Spacer(minLength: 30)
                }
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("Log In")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Register

struct OfflineView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("splash_pengu_track")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .blur(radius: 14)
                    .opacity(0.6)
                
                Image("pengu_track_trouble")
                    .resizable()
                    .frame(width: 250, height: 220)
            }
        }
        .ignoresSafeArea()
    }
}

struct RegisterView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var name: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var confirm: String = ""
    @State private var showError: Bool = false
    @State private var localError: String?

    var body: some View {
        ZStack {
            LinearGradient(colors: [IcyPalette.icy, IcyPalette.pure],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            SnowfallView().opacity(0.35).allowsHitTesting(false)

            ScrollView {
                VStack(spacing: 22) {
                    PenguinView(mood: .happy, stage: .chick, size: 130)
                        .padding(.top, 8)

                    VStack(spacing: 4) {
                        Text("Adopt a penguin")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Text("Create your account and start the journey.")
                            .font(IcyFont.body(14))
                            .foregroundColor(IcyPalette.muted)
                    }

                    IcyCard {
                        VStack(spacing: 14) {
                            IcyTextField(title: "Name", placeholder: "Your name",
                                         text: $name, icon: "person.fill",
                                         autocapitalization: .words)
                            IcyTextField(title: "Email", placeholder: "you@example.com",
                                         text: $email, icon: "envelope.fill",
                                         keyboardType: .emailAddress)
                            IcyTextField(title: "Password", placeholder: "At least 6 characters",
                                         text: $password, icon: "lock.fill", isSecure: true)
                            IcyTextField(title: "Confirm Password", placeholder: "Repeat password",
                                         text: $confirm, icon: "lock.rotation", isSecure: true)

                            if showError, let err = localError ?? authVM.lastError {
                                Text(err)
                                    .font(IcyFont.body(13, weight: .medium))
                                    .foregroundColor(IcyPalette.danger)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button("Create Account") {
                                guard password == confirm else {
                                    localError = "Passwords don't match."
                                    showError = true
                                    return
                                }
                                localError = nil
                                let ok = authVM.register(name: name, email: email, password: password)
                                if !ok { showError = true }
                            }
                            .buttonStyle(IcyPrimaryButtonStyle())

                            Button("Use Demo Account Instead") {
                                authVM.loginAsDemo()
                            }
                            .buttonStyle(IcySecondaryButtonStyle())
                        }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
    }
}
