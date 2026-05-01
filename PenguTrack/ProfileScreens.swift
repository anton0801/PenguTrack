import SwiftUI
import WebKit

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel
    @EnvironmentObject var notifVM: NotificationsViewModel

    @State private var editingName = false
    @State private var nameDraft: String = ""
    @State private var showSettings = false
    @State private var showActivity = false
    @State private var showTheme = false
    @State private var showNotifications = false

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(spacing: 18) {
                    header
                    statsCard
                    accountSection
                    appSection
                    aboutSection
                    Spacer(minLength: 80)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(appState)
                .environmentObject(authVM)
                .environmentObject(habitsVM)
                .environmentObject(penguinVM)
                .environmentObject(notifVM)
        }
        .sheet(isPresented: $showActivity) {
            ActivityHistoryView().environmentObject(habitsVM)
        }
        .sheet(isPresented: $showTheme) {
            ThemeView().environmentObject(appState)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationsCenterView()
                .environmentObject(habitsVM)
                .environmentObject(notifVM)
        }
    }

    // MARK: subviews

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Profile")
                    .font(IcyFont.title)
                    .foregroundColor(IcyPalette.text)
                Spacer()
                Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(IcyPalette.text)
                        .padding(10)
                        .background(Circle().fill(Color.white.opacity(0.7)))
                }
            }
        }
    }

    private var statsCard: some View {
        IcyCard {
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [IcyPalette.blue, IcyPalette.accent],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 86, height: 86)
                    PenguinView(mood: penguinVM.mood, stage: penguinVM.stage)
                        .frame(width: 70, height: 70)
                }
                if editingName {
                    HStack(spacing: 8) {
                        IcyTextField(title: "Name", placeholder: "Your name", text: $nameDraft)
                        Button(action: commitName) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Circle().fill(IcyPalette.accent))
                        }
                    }
                } else {
                    Text(authVM.user?.name ?? "Friend")
                        .font(IcyFont.headline)
                        .foregroundColor(IcyPalette.text)
                }

                if let user = authVM.user, !user.email.isEmpty {
                    Text(user.email)
                        .font(IcyFont.caption)
                        .foregroundColor(IcyPalette.textMuted)
                }

                HStack(spacing: 18) {
                    statBubble(value: "\(habitsVM.tasks.count)", label: "Tasks")
//                    statBubble(value: "\(xp)", label: "XP")
                    statBubble(value: penguinVM.stage.title, label: "Stage")
                }

                Button(action: toggleEdit) {
                    HStack(spacing: 6) {
                        Image(systemName: editingName ? "xmark" : "pencil")
                        Text(editingName ? "Cancel" : "Edit name")
                    }
                    .font(IcyFont.caption.weight(.semibold))
                    .foregroundColor(IcyPalette.accent)
                }
            }
            .padding(.vertical, 6)
        }
    }

    private func statBubble(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(IcyFont.headline)
                .foregroundColor(IcyPalette.text)
            Text(label)
                .font(IcyFont.caption)
                .foregroundColor(IcyPalette.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(IcyPalette.icy.opacity(0.7)))
    }

    private var accountSection: some View {
        IcyCard {
            VStack(spacing: 0) {
                IcySectionHeader(title: "Account").padding(.bottom, 8)
                ProfileRow(icon: "bell.fill", title: "Notifications",
                           subtitle: notifVM.notificationsEnabled ? "On" : "Off",
                           tint: IcyPalette.accent) { showNotifications = true }
                Divider().padding(.leading, 50)
                ProfileRow(icon: "list.bullet.rectangle.fill", title: "Activity History",
                           subtitle: "\(habitsVM.events.count) events",
                           tint: IcyPalette.blue) { showActivity = true }
                Divider().padding(.leading, 50)
                ProfileRow(icon: "paintpalette.fill", title: "Theme",
                           subtitle: appState.theme.title,
                           tint: IcyPalette.coldBlue) { showTheme = true }
            }
        }
    }

    private var appSection: some View {
        IcyCard {
            VStack(spacing: 0) {
                IcySectionHeader(title: "App").padding(.bottom, 8)
                ProfileRow(icon: "gearshape.fill", title: "Settings",
                           subtitle: "Preferences & data",
                           tint: IcyPalette.accent) { showSettings = true }
                Divider().padding(.leading, 50)
                ProfileRow(icon: "snowflake", title: "Environment",
                           subtitle: appState.environmentScene.title,
                           tint: IcyPalette.blue) {
                    // toggle to next scene
                    let all = EnvironmentScene.allCases
                    if let idx = all.firstIndex(of: appState.environmentScene) {
                        appState.environmentScene = all[(idx + 1) % all.count]
                    }
                }
            }
        }
    }

    private var aboutSection: some View {
        IcyCard {
            VStack(alignment: .leading, spacing: 8) {
                IcySectionHeader(title: "About")
                Text("Pengu Track helps you build healthy daily habits — by caring for a little penguin who depends on you.")
                    .font(IcyFont.caption)
                    .foregroundColor(IcyPalette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Text("Version")
                        .font(IcyFont.caption)
                        .foregroundColor(IcyPalette.textMuted)
                    Spacer()
                    Text("1.0.0")
                        .font(IcyFont.caption.weight(.semibold))
                        .foregroundColor(IcyPalette.text)
                }
                .padding(.top, 4)
            }
        }
    }

    private func toggleEdit() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            editingName.toggle()
            nameDraft = authVM.user?.name ?? ""
        }
    }

    private func commitName() {
        let trimmed = nameDraft.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        authVM.updateName(trimmed)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            editingName = false
        }
    }
}
final class WebCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = PenguConstants.cookieIglu
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        print("\(PenguConstants.logIcon) Load: \(url.absoluteString)")
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

private struct ProfileRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(tint.opacity(0.18))
                        .frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(tint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(IcyFont.bodyText.weight(.semibold))
                        .foregroundColor(IcyPalette.text)
                    Text(subtitle)
                        .font(IcyFont.caption)
                        .foregroundColor(IcyPalette.textMuted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(IcyPalette.textMuted)
            }
            .padding(.vertical, 10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Settings

struct SettingsView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel
    @EnvironmentObject var notifVM: NotificationsViewModel

    @State private var showThemePicker = false
    @State private var showLogoutConfirm = false
    @State private var showDeleteConfirm = false
    @State private var feedback: String?

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(spacing: 16) {
                    headerBar
                    appearanceSection
                    notificationsSection
                    feelSection
                    dataSection
                    accountActions
                    Spacer(minLength: 60)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            if let f = feedback {
                feedbackBanner(text: f)
            }
        }
        .actionSheet(isPresented: $showLogoutConfirm) {
            ActionSheet(
                title: Text("Log out?"),
                message: Text("You can log in again at any time."),
                buttons: [
                    .destructive(Text("Log out")) { performLogout() },
                    .cancel()
                ]
            )
        }
        .alert(isPresented: $showDeleteConfirm) {
            Alert(
                title: Text("Delete account?"),
                message: Text("This will erase all your data permanently — tasks, progress, rewards. The penguin will hibernate."),
                primaryButton: .destructive(Text("Delete")) { performDelete() },
                secondaryButton: .cancel()
            )
        }
        .sheet(isPresented: $showThemePicker) {
            ThemeView().environmentObject(appState)
        }
    }

    private var headerBar: some View {
        HStack {
            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.8)))
            }
            Spacer()
            Text("Settings")
                .font(IcyFont.headline)
                .foregroundColor(IcyPalette.text)
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
    }

    private var appearanceSection: some View {
        IcyCard {
            VStack(spacing: 0) {
                IcySectionHeader(title: "Appearance").padding(.bottom, 8)
                Button(action: { showThemePicker = true }) {
                    HStack(spacing: 12) {
                        themeIcon
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Theme")
                                .font(IcyFont.bodyText.weight(.semibold))
                                .foregroundColor(IcyPalette.text)
                            Text(appState.theme.title)
                                .font(IcyFont.caption)
                                .foregroundColor(IcyPalette.textMuted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(IcyPalette.textMuted)
                    }
                    .padding(.vertical, 8)
                }
                .buttonStyle(PlainButtonStyle())

                Divider().padding(.leading, 50)

                Toggle(isOn: $appState.autoEnvByTime) {
                    HStack(spacing: 12) {
                        smallIcon("clock.fill", tint: IcyPalette.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Auto environment")
                                .font(IcyFont.bodyText.weight(.semibold))
                                .foregroundColor(IcyPalette.text)
                            Text("Change scene by time of day")
                                .font(IcyFont.caption)
                                .foregroundColor(IcyPalette.textMuted)
                        }
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: IcyPalette.accent))
                .onChange(of: appState.autoEnvByTime) { newVal in
                    if newVal { appState.applyAutoEnvironmentIfEnabled() }
                }
                .padding(.vertical, 8)
            }
        }
    }

    private var themeIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: gradientFor(theme: appState.theme),
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 36, height: 36)
            Image(systemName: "paintpalette.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
        }
    }

    private func gradientFor(theme: AppTheme) -> [Color] {
        switch theme {
        case .icyBlue:    return [IcyPalette.accent, IcyPalette.coldBlue]
        case .softWhite:  return [IcyPalette.icy, IcyPalette.blue]
        case .nightFrost: return [Color(hex: "1E293B"), Color(hex: "475569")]
        }
    }

    private var notificationsSection: some View {
        IcyCard {
            VStack(spacing: 0) {
                IcySectionHeader(title: "Notifications").padding(.bottom, 8)
                Toggle(isOn: $notifVM.notificationsEnabled) {
                    HStack(spacing: 12) {
                        smallIcon("bell.fill", tint: IcyPalette.accent)
                        Text("Reminders")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: IcyPalette.accent))
                .onChange(of: notifVM.notificationsEnabled) { enabled in
                    if enabled {
                        notifVM.requestAuthorizationIfNeeded()
                        notifVM.rescheduleAll(habitsVM.tasks)
                        flash("Notifications enabled")
                    } else {
                        notifVM.cancelAll()
                        flash("Notifications disabled")
                    }
                }
                .padding(.vertical, 8)

                Divider().padding(.leading, 50)

                Toggle(isOn: $notifVM.dailyDigestEnabled) {
                    HStack(spacing: 12) {
                        smallIcon("sun.max.fill", tint: IcyPalette.coldBlue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Daily digest")
                                .font(IcyFont.bodyText.weight(.semibold))
                                .foregroundColor(IcyPalette.text)
                            Text("Morning summary at \(formatHour(notifVM.dailyDigestHour))")
                                .font(IcyFont.caption)
                                .foregroundColor(IcyPalette.textMuted)
                        }
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: IcyPalette.accent))
                .onChange(of: notifVM.dailyDigestEnabled) { _ in
                    notifVM.rescheduleAll(habitsVM.tasks)
                }
                .padding(.vertical, 8)

                if notifVM.dailyDigestEnabled {
                    Divider().padding(.leading, 50)
                    HStack(spacing: 12) {
                        smallIcon("clock.fill", tint: IcyPalette.blue)
                        Text("Hour")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Stepper("", value: Binding(
                            get: { notifVM.dailyDigestHour },
                            set: { notifVM.dailyDigestHour = $0
                                   notifVM.rescheduleAll(habitsVM.tasks) }
                        ), in: 0...23)
                        .labelsHidden()
                        Text(formatHour(notifVM.dailyDigestHour))
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.accent)
                            .frame(width: 60, alignment: .trailing)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }

    private var feelSection: some View {
        IcyCard {
            VStack(spacing: 0) {
                IcySectionHeader(title: "Feel").padding(.bottom, 8)
                Toggle(isOn: $appState.hapticsEnabled) {
                    HStack(spacing: 12) {
                        smallIcon("waveform", tint: IcyPalette.accent)
                        Text("Haptic feedback")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: IcyPalette.accent))
                .onChange(of: appState.hapticsEnabled) { enabled in
                    if enabled {
                        let g = UIImpactFeedbackGenerator(style: .light)
                        g.impactOccurred()
                    }
                }
                .padding(.vertical, 8)

                Divider().padding(.leading, 50)

                Toggle(isOn: $appState.soundEnabled) {
                    HStack(spacing: 12) {
                        smallIcon("speaker.wave.2.fill", tint: IcyPalette.blue)
                        Text("Sound effects")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                    }
                }
                .toggleStyle(SwitchToggleStyle(tint: IcyPalette.accent))
                .padding(.vertical, 8)
            }
        }
    }

    private var dataSection: some View {
        IcyCard {
            VStack(spacing: 0) {
                IcySectionHeader(title: "Data").padding(.bottom, 8)
                Button(action: resetRewards) {
                    HStack(spacing: 12) {
                        smallIcon("gift.fill", tint: IcyPalette.coldBlue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Reset rewards")
                                .font(IcyFont.bodyText.weight(.semibold))
                                .foregroundColor(IcyPalette.text)
                            Text("Re-evaluate from current XP")
                                .font(IcyFont.caption)
                                .foregroundColor(IcyPalette.textMuted)
                        }
                        Spacer()
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(IcyPalette.textMuted)
                    }
                    .padding(.vertical, 8)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private var accountActions: some View {
        VStack(spacing: 12) {
            if let user = authVM.user {
                Text(user.isGuest ? "Signed in as guest" : "Signed in as \(user.email.isEmpty ? user.name : user.email)")
                    .font(IcyFont.caption)
                    .foregroundColor(IcyPalette.textMuted)
            }

            Button("Log out") { showLogoutConfirm = true }
                .buttonStyle(IcySecondaryButtonStyle())

            Button(action: { showDeleteConfirm = true }) {
                HStack(spacing: 6) {
                    Image(systemName: "trash.fill")
                    Text("Delete account")
                }
                .font(IcyFont.bodyText.weight(.semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(LinearGradient(colors: [Color(hex: "EF4444"), Color(hex: "B91C1C")],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.top, 8)
    }

    // MARK: helpers

    private func smallIcon(_ name: String, tint: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10).fill(tint.opacity(0.18))
                .frame(width: 36, height: 36)
            Image(systemName: name)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(tint)
        }
    }

    private func feedbackBanner(text: String) -> some View {
        VStack {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
                Text(text).font(IcyFont.bodyText.weight(.semibold)).foregroundColor(.white)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(IcyPalette.accent))
            Spacer()
        }
        .padding(.top, 50)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func flash(_ msg: String) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { feedback = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { feedback = nil }
        }
    }

    private func formatHour(_ h: Int) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        var comps = DateComponents()
        comps.hour = h
        comps.minute = 0
        let cal = Calendar.current
        if let d = cal.date(from: comps) { return f.string(from: d) }
        return "\(h):00"
    }

    private func resetRewards() {
        penguinVM.resetRewards()
        penguinVM.recompute(from: habitsVM.tasks)
        flash("Rewards reset")
    }

    private func performLogout() {
        notifVM.cancelAll()
        authVM.logout()
        presentationMode.wrappedValue.dismiss()
    }

    private func performDelete() {
        notifVM.cancelAll()
        let purge: () -> Void = {
            self.habitsVM.purgeAll()
            self.penguinVM.resetRewards()
            self.penguinVM.recompute(from: self.habitsVM.tasks)
        }
        authVM.deleteAccount(purgeAll: purge)
        presentationMode.wrappedValue.dismiss()
    }
}


extension WebCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current; print("✅ \(PenguConstants.logIcon) Commit: \(current.absoluteString)") }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
struct ThemeView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack {
            IcyBackground()
            VStack(spacing: 16) {
                headerBar
                preview
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(AppTheme.allCases, id: \.self) { theme in
                            ThemeCard(
                                theme: theme,
                                selected: appState.theme == theme,
                                onTap: { select(theme) }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
                Spacer()
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.8)))
            }
            Spacer()
            Text("Theme")
                .font(IcyFont.headline)
                .foregroundColor(IcyPalette.text)
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var preview: some View {
        IcyCard {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: previewGradient,
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 70, height: 70)
                    Image(systemName: "snowflake")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(appState.theme.title)
                        .font(IcyFont.headline)
                        .foregroundColor(IcyPalette.text)
                    Text("Tap a card below to preview")
                        .font(IcyFont.caption)
                        .foregroundColor(IcyPalette.textMuted)
                }
                Spacer()
            }
        }
        .padding(.horizontal, 16)
    }

    private var previewGradient: [Color] {
        switch appState.theme {
        case .icyBlue:    return [IcyPalette.accent, IcyPalette.coldBlue]
        case .softWhite:  return [IcyPalette.icy, IcyPalette.blue]
        case .nightFrost: return [Color(hex: "1E293B"), Color(hex: "475569")]
        }
    }

    private func select(_ theme: AppTheme) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            appState.theme = theme
        }
        let g = UINotificationFeedbackGenerator()
        if appState.hapticsEnabled { g.notificationOccurred(.success) }
    }
}

extension WebCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { return true }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
        let velocity = pan.velocity(in: view), translation = pan.translation(in: view)
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}

private struct ThemeCard: View {
    let theme: AppTheme
    let selected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(LinearGradient(colors: gradient,
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 56, height: 56)
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(theme.title)
                        .font(IcyFont.bodyText.weight(.semibold))
                        .foregroundColor(IcyPalette.text)
                    Text(subtitle)
                        .font(IcyFont.caption)
                        .foregroundColor(IcyPalette.textMuted)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(IcyPalette.accent)
                } else {
                    Image(systemName: "circle")
                        .font(.system(size: 22))
                        .foregroundColor(IcyPalette.textMuted.opacity(0.5))
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white.opacity(0.8))
                    .shadow(color: selected ? IcyPalette.accent.opacity(0.25) : .black.opacity(0.06),
                            radius: selected ? 14 : 8, x: 0, y: 6)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(selected ? IcyPalette.accent : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var gradient: [Color] {
        switch theme {
        case .icyBlue:    return [IcyPalette.accent, IcyPalette.coldBlue]
        case .softWhite:  return [IcyPalette.icy, IcyPalette.blue]
        case .nightFrost: return [Color(hex: "1E293B"), Color(hex: "475569")]
        }
    }

    private var icon: String {
        switch theme {
        case .icyBlue:    return "drop.fill"
        case .softWhite:  return "snowflake"
        case .nightFrost: return "moon.stars.fill"
        }
    }

    private var subtitle: String {
        switch theme {
        case .icyBlue:    return "Cool tones, classic light"
        case .softWhite:  return "Bright minimalist daylight"
        case .nightFrost: return "Deep dark mode"
        }
    }
}

// MARK: - Activity History

struct ActivityHistoryView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var habitsVM: HabitsViewModel

    var body: some View {
        ZStack {
            IcyBackground()
            VStack(spacing: 16) {
                headerBar
                if habitsVM.events.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(habitsVM.events) { event in
                                EventRow(event: event)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
    }

    private var headerBar: some View {
        HStack {
            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.8)))
            }
            Spacer()
            Text("Activity")
                .font(IcyFont.headline)
                .foregroundColor(IcyPalette.text)
            Spacer()
            Button(action: clear) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.8)))
            }
            .opacity(habitsVM.events.isEmpty ? 0.4 : 1)
            .disabled(habitsVM.events.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Color.white.opacity(0.7)).frame(width: 100, height: 100)
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 38, weight: .light))
                    .foregroundColor(IcyPalette.accent)
            }
            Text("No activity yet")
                .font(IcyFont.headline)
                .foregroundColor(IcyPalette.text)
            Text("Complete tasks and the timeline will fill up.")
                .font(IcyFont.caption)
                .foregroundColor(IcyPalette.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            Spacer()
        }
        .padding(.top, 60)
    }

    private func clear() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            habitsVM.events.removeAll()
        }
    }
}
extension WebCoordinator: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self; popup.uiDelegate = self; popup.allowsBackForwardNavigationGestures = true
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup); popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([popup.topAnchor.constraint(equalTo: webView.topAnchor), popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor), popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor), popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)])
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:))); gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture); popup.addGestureRecognizer(gesture); popups.append(popup)
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" { popup.load(navigationAction.request) }
        return popup
    }
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        let translation = recognizer.translation(in: popupView), velocity = recognizer.velocity(in: popupView)
        switch recognizer.state {
        case .changed: if translation.x > 0 { popupView.transform = CGAffineTransform(translationX: translation.x, y: 0) }
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            if shouldClose { UIView.animate(withDuration: 0.25, animations: { popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0) }) { [weak self] _ in self?.dismissTopPopup() }
            } else { UIView.animate(withDuration: 0.2) { popupView.transform = .identity } }
        default: break
        }
    }
    private func dismissTopPopup() { guard let last = popups.last else { return }; last.removeFromSuperview(); popups.removeLast() }
    func webViewDidClose(_ webView: WKWebView) { if let index = popups.firstIndex(of: webView) { webView.removeFromSuperview(); popups.remove(at: index) } }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
}

private struct EventRow: View {
    let event: ActivityEvent

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(event.tint.opacity(0.18))
                    .frame(width: 42, height: 42)
                Image(systemName: event.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(event.tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(IcyFont.bodyText.weight(.semibold))
                    .foregroundColor(IcyPalette.text)
                Text(event.subtitle)
                    .font(IcyFont.caption)
                    .foregroundColor(IcyPalette.textMuted)
                    .lineLimit(2)
            }
            Spacer()
            Text(relative(event.timestamp))
                .font(IcyFont.caption)
                .foregroundColor(IcyPalette.textMuted)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.8))
                .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 3)
        )
    }

    private func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: date, relativeTo: Date())
    }
}
