//
//  Models.swift
//  Pengu Track
//

import SwiftUI

// MARK: - Penguin State

enum PenguinMood: String, Codable, CaseIterable {
    case cold       // ❄️ ничего не сделано
    case normal     // 🙂 что-то сделано
    case happy      // 🐧 всё отлично

    var title: String {
        switch self {
        case .cold:   return "Cold"
        case .normal: return "Cozy"
        case .happy:  return "Happy"
        }
    }
    var emoji: String {
        switch self {
        case .cold:   return "❄️"
        case .normal: return "🙂"
        case .happy:  return "🐧"
        }
    }
    var temperatureC: Int {
        switch self {
        case .cold:   return -12
        case .normal: return 2
        case .happy:  return 14
        }
    }
    var description: String {
        switch self {
        case .cold:   return "Your penguin is freezing. Complete a task to warm him up."
        case .normal: return "Your penguin is doing okay. Keep going!"
        case .happy:  return "Your penguin is glowing with joy. Amazing work!"
        }
    }
}

enum PenguinStage: Int, Codable, CaseIterable {
    case egg = 0
    case chick = 1
    case junior = 2
    case adult = 3
    case explorer = 4

    var title: String {
        switch self {
        case .egg: return "Egg"
        case .chick: return "Chick"
        case .junior: return "Junior"
        case .adult: return "Adult"
        case .explorer: return "Explorer"
        }
    }

    var threshold: Int {
        switch self {
        case .egg: return 0
        case .chick: return 30
        case .junior: return 90
        case .adult: return 200
        case .explorer: return 400
        }
    }

    static func stage(for xp: Int) -> PenguinStage {
        var current: PenguinStage = .egg
        for s in PenguinStage.allCases where xp >= s.threshold {
            current = s
        }
        return current
    }
}

enum EnvironmentScene: String, Codable, CaseIterable {
    case ice = "Ice"
    case snow = "Snow"
    case night = "Night"
    case aurora = "Aurora"
    
    var title: String { rawValue }
}

enum AppTheme: String, Codable, CaseIterable {
    case icyBlue   = "Icy Blue"
    case softWhite = "Soft White"
    case nightFrost = "Night Frost"
    
    var title: String { rawValue }
}

// MARK: - Task / Habit Model

enum TaskCategory: String, Codable, CaseIterable, Identifiable {
    case morning, focus, body, mind, evening, custom
    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "Morning"
        case .focus:   return "Focus"
        case .body:    return "Body"
        case .mind:    return "Mind"
        case .evening: return "Evening"
        case .custom:  return "Custom"
        }
    }
    var icon: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .focus:   return "target"
        case .body:    return "figure.walk"
        case .mind:    return "brain.head.profile"
        case .evening: return "moon.stars.fill"
        case .custom:  return "snowflake"
        }
    }
    var tint: Color {
        switch self {
        case .morning: return Color(hex: "F59E0B")
        case .focus:   return Color(hex: "0EA5E9")
        case .body:    return Color(hex: "10B981")
        case .mind:    return Color(hex: "8B5CF6")
        case .evening: return Color(hex: "6366F1")
        case .custom:  return Color(hex: "7DD3FC")
        }
    }
}

enum Repeat: String, Codable, CaseIterable, Identifiable {
    case daily, weekdays, weekends, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .daily: return "Daily"
        case .weekdays: return "Weekdays"
        case .weekends: return "Weekends"
        case .custom: return "One-off"
        }
    }
}

struct HabitTask: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var category: TaskCategory = .morning
    var time: Date = Date()
    var repeatRule: Repeat = .daily
    var reminder: Bool = true
    var createdAt: Date = Date()
    /// Map of "yyyy-MM-dd" → completed flag
    var completion: [String: Bool] = [:]

    func isCompleted(on date: Date) -> Bool {
        completion[Self.key(for: date)] == true
    }

    mutating func setCompleted(_ value: Bool, on date: Date) {
        completion[Self.key(for: date)] = value
    }

    static func key(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }

    /// Number of completed days in the last `days` days (including today).
    func recentCompletionCount(days: Int) -> Int {
        let cal = Calendar.current
        var count = 0
        for i in 0..<days {
            if let d = cal.date(byAdding: .day, value: -i, to: Date()), isCompleted(on: d) {
                count += 1
            }
        }
        return count
    }

    /// Current streak: consecutive completed days ending today.
    var currentStreak: Int {
        let cal = Calendar.current
        var streak = 0
        var day = Date()
        while isCompleted(on: day) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }
}

// MARK: - Reward

struct Reward: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var icon: String
    var requiredXP: Int
    var unlockedAt: Date?

    var isUnlocked: Bool { unlockedAt != nil }
}

// MARK: - User

struct AppUser: Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var email: String
    var isGuest: Bool = false
    var joinDate: Date = Date()
}

// MARK: - Activity Event (for history feed)

struct ActivityEvent: Identifiable, Codable, Hashable {
    enum Kind: String, Codable {
        case taskCompleted, taskAdded, taskDeleted, rewardUnlocked, stageUp, focusSession
    }
    var id: UUID = UUID()
    var kind: Kind
    var title: String
    var subtitle: String
    var timestamp: Date = Date()

    var icon: String {
        switch kind {
        case .taskCompleted: return "checkmark.circle.fill"
        case .taskAdded:     return "plus.circle.fill"
        case .taskDeleted:   return "trash.circle.fill"
        case .rewardUnlocked: return "star.circle.fill"
        case .stageUp:       return "sparkles"
        case .focusSession:  return "timer"
        }
    }

    var tint: Color {
        switch kind {
        case .taskCompleted: return IcyPalette.success
        case .taskAdded:     return IcyPalette.deepAccent
        case .taskDeleted:   return IcyPalette.danger
        case .rewardUnlocked: return Color(hex: 0xF59E0B)
        case .stageUp:       return Color(hex: 0xA855F7)
        case .focusSession:  return IcyPalette.accent
        }
    }
}
