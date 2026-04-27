//
//  ViewModels.swift
//  Pengu Track
//

import SwiftUI
import Combine
import UserNotifications

// MARK: - AppState (theme, env, onboarding, app-wide settings)

final class AppState: ObservableObject {
    // Persisted via UserDefaults
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("appTheme") private var appThemeRaw: String = AppTheme.icyBlue.rawValue
    @AppStorage("environmentScene") private var environmentSceneRaw: String = EnvironmentScene.ice.rawValue
    @AppStorage("hapticsEnabled") var hapticsEnabled: Bool = true
    @AppStorage("soundEnabled") var soundEnabled: Bool = true
    @AppStorage("autoEnvByTime") var autoEnvByTime: Bool = true

    var theme: AppTheme {
        get { AppTheme(rawValue: appThemeRaw) ?? .icyBlue }
        set {
            appThemeRaw = newValue.rawValue
            objectWillChange.send()
        }
    }

    var environmentScene: EnvironmentScene {
        get { EnvironmentScene(rawValue: environmentSceneRaw) ?? .ice }
        set {
            environmentSceneRaw = newValue.rawValue
            objectWillChange.send()
        }
    }

    var resolvedColorScheme: ColorScheme? {
        switch theme {
        case .icyBlue, .softWhite: return .light
        case .nightFrost:          return .dark
        }
    }

    func applyAutoEnvironmentIfEnabled() {
        guard autoEnvByTime else { return }
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<10:  environmentScene = .snow
        case 10..<18: environmentScene = .ice
        case 18..<22: environmentScene = .aurora
        default:      environmentScene = .night
        }
    }
}

// MARK: - Auth

final class AuthViewModel: ObservableObject {
    @Published private(set) var user: AppUser?
    @Published var isAuthenticated: Bool = false
    @Published var lastError: String?

    private let userKey = "pengu.user"
    private let credsKey = "pengu.creds" // [email: password] (demo only — local)

    init() {
        loadSession()
    }

    private func loadSession() {
        if let data = UserDefaults.standard.data(forKey: userKey),
           let u = try? JSONDecoder().decode(AppUser.self, from: data) {
            self.user = u
            self.isAuthenticated = true
        }
    }

    private func persistSession() {
        if let user, let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: userKey)
        }
    }

    private func clearSession() {
        UserDefaults.standard.removeObject(forKey: userKey)
    }

    private func loadCreds() -> [String: String] {
        guard let data = UserDefaults.standard.data(forKey: credsKey),
              let dict = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return dict
    }

    private func saveCreds(_ dict: [String: String]) {
        if let data = try? JSONEncoder().encode(dict) {
            UserDefaults.standard.set(data, forKey: credsKey)
        }
    }

    @discardableResult
    func register(name: String, email: String, password: String) -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces).lowercased()

        guard !trimmedName.isEmpty else { lastError = "Please enter your name."; return false }
        guard isValidEmail(trimmedEmail) else { lastError = "Please enter a valid email."; return false }
        guard password.count >= 6 else { lastError = "Password must be at least 6 characters."; return false }

        var creds = loadCreds()
        if creds[trimmedEmail] != nil {
            lastError = "An account with this email already exists."
            return false
        }
        creds[trimmedEmail] = password
        saveCreds(creds)

        let newUser = AppUser(name: trimmedName, email: trimmedEmail, isGuest: false, joinDate: Date())
        self.user = newUser
        self.isAuthenticated = true
        self.lastError = nil
        persistSession()
        return true
    }

    @discardableResult
    func login(email: String, password: String) -> Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard isValidEmail(trimmedEmail) else { lastError = "Please enter a valid email."; return false }

        let creds = loadCreds()
        if let saved = creds[trimmedEmail], saved == password {
            self.user = AppUser(name: trimmedEmail.components(separatedBy: "@").first?.capitalized ?? "Friend",
                                email: trimmedEmail, isGuest: false)
            self.isAuthenticated = true
            self.lastError = nil
            persistSession()
            return true
        }

        // Demo account fallback (always accepted)
        if trimmedEmail == "demo@pengu.app" && password == "demo1234" {
            self.user = AppUser(name: "Demo Explorer", email: trimmedEmail, isGuest: false)
            self.isAuthenticated = true
            self.lastError = nil
            persistSession()
            return true
        }

        lastError = "Incorrect email or password."
        return false
    }

    func loginAsDemo() {
        self.user = AppUser(name: "Demo Explorer", email: "demo@pengu.app", isGuest: false)
        self.isAuthenticated = true
        self.lastError = nil
        persistSession()
    }

    func continueAsGuest() {
        self.user = AppUser(name: "Guest", email: "", isGuest: true)
        self.isAuthenticated = true
        self.lastError = nil
        persistSession()
    }

    func updateName(_ name: String) {
        guard var u = user else { return }
        u.name = name
        self.user = u
        persistSession()
    }

    func logout() {
        self.user = nil
        self.isAuthenticated = false
        clearSession()
    }

    /// Fully wipe local data and credentials for the current user.
    func deleteAccount(purgeAll: () -> Void) {
        if let email = user?.email, !email.isEmpty {
            var creds = loadCreds()
            creds.removeValue(forKey: email)
            saveCreds(creds)
        }
        purgeAll()
        clearSession()
        self.user = nil
        self.isAuthenticated = false
    }

    private func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }
}

// MARK: - Habits VM

final class HabitsViewModel: ObservableObject {
    @Published var tasks: [HabitTask] = [] {
        didSet { persist() }
    }
    @Published var events: [ActivityEvent] = [] {
        didSet { persistEvents() }
    }

    private let tasksKey = "pengu.tasks"
    private let eventsKey = "pengu.events"

    init() {
        load()
        if tasks.isEmpty {
            seedDefault()
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: tasksKey),
           let arr = try? JSONDecoder().decode([HabitTask].self, from: data) {
            self.tasks = arr
        }
        if let data = UserDefaults.standard.data(forKey: eventsKey),
           let arr = try? JSONDecoder().decode([ActivityEvent].self, from: data) {
            self.events = arr
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(data, forKey: tasksKey)
        }
    }

    private func persistEvents() {
        if let data = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(data, forKey: eventsKey)
        }
    }

    private func seedDefault() {
        let cal = Calendar.current
        let today = Date()
        func at(_ h: Int, _ m: Int) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: today) ?? today
        }
        tasks = [
            HabitTask(title: "Morning stretch", category: .morning, time: at(7, 30)),
            HabitTask(title: "Drink a glass of water", category: .body, time: at(8, 0)),
            HabitTask(title: "Deep work block", category: .focus, time: at(10, 0)),
            HabitTask(title: "Read for 20 minutes", category: .mind, time: at(14, 0)),
            HabitTask(title: "Evening walk", category: .evening, time: at(20, 0))
        ]
    }

    // MARK: CRUD

    func add(_ task: HabitTask) {
        tasks.append(task)
        log(.taskAdded, title: "Added “\(task.title)”", subtitle: task.category.title)
    }

    func update(_ task: HabitTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx] = task
    }

    func delete(_ task: HabitTask) {
        tasks.removeAll { $0.id == task.id }
        log(.taskDeleted, title: "Removed “\(task.title)”", subtitle: "")
    }

    func delete(at offsets: IndexSet, in source: [HabitTask]) {
        let ids = offsets.map { source[$0].id }
        for id in ids {
            if let t = tasks.first(where: { $0.id == id }) {
                delete(t)
            }
        }
    }

    func toggleCompleted(_ task: HabitTask, on date: Date = Date()) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let was = tasks[idx].isCompleted(on: date)
        tasks[idx].setCompleted(!was, on: date)
        if !was {
            log(.taskCompleted, title: "Completed “\(tasks[idx].title)”", subtitle: timeString(date))
        }
    }

    func purgeAll() {
        tasks = []
        events = []
        UserDefaults.standard.removeObject(forKey: tasksKey)
        UserDefaults.standard.removeObject(forKey: eventsKey)
        seedDefault()
    }

    // MARK: Aggregations

    func tasks(for date: Date) -> [HabitTask] {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: date) // 1=Sun…7=Sat
        return tasks.filter { task in
            switch task.repeatRule {
            case .daily: return true
            case .weekdays: return (2...6).contains(weekday)
            case .weekends: return weekday == 1 || weekday == 7
            case .custom:
                return cal.isDate(task.createdAt, inSameDayAs: date) || task.isCompleted(on: date)
            }
        }
        .sorted { lhs, rhs in
            let l = cal.dateComponents([.hour, .minute], from: lhs.time)
            let r = cal.dateComponents([.hour, .minute], from: rhs.time)
            if (l.hour ?? 0) != (r.hour ?? 0) { return (l.hour ?? 0) < (r.hour ?? 0) }
            return (l.minute ?? 0) < (r.minute ?? 0)
        }
    }

    func completionRatio(for date: Date) -> Double {
        let list = tasks(for: date)
        guard !list.isEmpty else { return 0 }
        let done = list.filter { $0.isCompleted(on: date) }.count
        return Double(done) / Double(list.count)
    }

    func totalCompletionsLast(days: Int) -> Int {
        var total = 0
        let cal = Calendar.current
        for i in 0..<days {
            if let d = cal.date(byAdding: .day, value: -i, to: Date()) {
                total += tasks(for: d).filter { $0.isCompleted(on: d) }.count
            }
        }
        return total
    }

    func totalXP() -> Int {
        // Each completion = 5 XP
        var total = 0
        for t in tasks {
            total += t.completion.values.filter { $0 }.count * 5
        }
        return total
    }

    // MARK: Activity log

    func log(_ kind: ActivityEvent.Kind, title: String, subtitle: String) {
        let evt = ActivityEvent(kind: kind, title: title, subtitle: subtitle)
        events.insert(evt, at: 0)
        if events.count > 200 {
            events.removeLast(events.count - 200)
        }
    }

    private func timeString(_ d: Date) -> String {
        let f = DateFormatter(); f.timeStyle = .short
        return f.string(from: d)
    }
}

// MARK: - Penguin VM

final class PenguinViewModel: ObservableObject {
    @Published var mood: PenguinMood = .normal
    @Published var stage: PenguinStage = .egg
    @Published var temperatureC: Int = 0
    @Published var rewards: [Reward] = []

    private let rewardsKey = "pengu.rewards"

    init() {
        loadRewards()
        if rewards.isEmpty { seedRewards() }
    }

    func recompute(from tasks: [HabitTask]) {
        let cal = Calendar.current
        let today = Date()
        let todays = tasks.filter { task in
            switch task.repeatRule {
            case .daily: return true
            case .weekdays:
                let w = cal.component(.weekday, from: today); return (2...6).contains(w)
            case .weekends:
                let w = cal.component(.weekday, from: today); return w == 1 || w == 7
            case .custom:
                return cal.isDate(task.createdAt, inSameDayAs: today) || task.isCompleted(on: today)
            }
        }
        let total = todays.count
        let done = todays.filter { $0.isCompleted(on: today) }.count

        let ratio = total == 0 ? 0 : Double(done) / Double(total)
        let newMood: PenguinMood
        if ratio <= 0.0 {
            newMood = .cold
        } else if ratio < 0.7 {
            newMood = .normal
        } else {
            newMood = .happy
        }

        // XP across all time
        var xp = 0
        for t in tasks {
            xp += t.completion.values.filter { $0 }.count * 5
        }

        let newStage = PenguinStage.stage(for: xp)
        let stageChanged = newStage.rawValue > stage.rawValue

        DispatchQueue.main.async {
            self.mood = newMood
            self.temperatureC = newMood.temperatureC
            self.stage = newStage
            self.unlockEligibleRewards(xp: xp)
            if stageChanged {
                NotificationCenter.default.post(name: .penguinStageUp, object: newStage)
            }
        }
    }

    private func seedRewards() {
        rewards = [
            Reward(title: "First Spark",   icon: "sparkles",                 requiredXP: 10),
            Reward(title: "Cozy Scarf",    icon: "scribble.variable",        requiredXP: 30),
            Reward(title: "Snow Boots",    icon: "snowflake",                requiredXP: 60),
            Reward(title: "Iceberg Friend",icon: "cube.transparent",         requiredXP: 120),
            Reward(title: "Aurora Cloak",  icon: "rays",                     requiredXP: 200),
            Reward(title: "Polar Crown",   icon: "crown.fill",               requiredXP: 320),
            Reward(title: "Explorer Map",  icon: "map.fill",                 requiredXP: 450),
            Reward(title: "Northern Star", icon: "star.fill",                requiredXP: 600)
        ]
        persistRewards()
    }

    private func unlockEligibleRewards(xp: Int) {
        var changed = false
        for i in rewards.indices {
            if !rewards[i].isUnlocked, xp >= rewards[i].requiredXP {
                rewards[i].unlockedAt = Date()
                changed = true
                NotificationCenter.default.post(name: .rewardUnlocked, object: rewards[i])
            }
        }
        if changed { persistRewards() }
    }

    private func loadRewards() {
        if let data = UserDefaults.standard.data(forKey: rewardsKey),
           let arr = try? JSONDecoder().decode([Reward].self, from: data) {
            self.rewards = arr
        }
    }

    private func persistRewards() {
        if let data = try? JSONEncoder().encode(rewards) {
            UserDefaults.standard.set(data, forKey: rewardsKey)
        }
    }

    func resetRewards() {
        rewards = []
        UserDefaults.standard.removeObject(forKey: rewardsKey)
        seedRewards()
    }
}

extension Notification.Name {
    static let penguinStageUp = Notification.Name("penguinStageUp")
    static let rewardUnlocked = Notification.Name("rewardUnlocked")
}

// MARK: - Notifications VM

final class NotificationsViewModel: ObservableObject {
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true
    @AppStorage("dailyDigestEnabled") var dailyDigestEnabled: Bool = false
    @AppStorage("dailyDigestHour") var dailyDigestHour: Int = 8
    @AppStorage("authorizationGranted") var authorizationGranted: Bool = false

    private let center = UNUserNotificationCenter.current()

    func requestAuthorizationIfNeeded(completion: ((Bool) -> Void)? = nil) {
        center.getNotificationSettings { [weak self] settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                DispatchQueue.main.async {
                    self?.authorizationGranted = true
                    completion?(true)
                }
            case .notDetermined:
                self?.center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                    DispatchQueue.main.async {
                        self?.authorizationGranted = granted
                        completion?(granted)
                    }
                }
            default:
                DispatchQueue.main.async {
                    self?.authorizationGranted = false
                    completion?(false)
                }
            }
        }
    }

    func scheduleReminder(for task: HabitTask) {
        guard notificationsEnabled, task.reminder else { return }
        cancelReminder(for: task)

        let content = UNMutableNotificationContent()
        content.title = "🐧 \(task.title)"
        content.body  = "Your penguin is waiting — let's keep him warm."
        content.sound = .default

        let comps = Calendar.current.dateComponents([.hour, .minute], from: task.time)
        var triggerComps = DateComponents()
        triggerComps.hour = comps.hour
        triggerComps.minute = comps.minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComps, repeats: true)
        let request = UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelReminder(for task: HabitTask) {
        center.removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    func rescheduleAll(_ tasks: [HabitTask]) {
        cancelAll()
        guard notificationsEnabled else { return }
        for t in tasks where t.reminder { scheduleReminder(for: t) }

        if dailyDigestEnabled {
            let content = UNMutableNotificationContent()
            content.title = "Good morning ❄️"
            content.body  = "Your penguin is ready for a great day. Open Pengu Track."
            content.sound = .default
            var comps = DateComponents()
            comps.hour = dailyDigestHour
            comps.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(identifier: "pengu.daily.digest", content: content, trigger: trigger)
            center.add(req)
        }
    }
}
