//
//  MainTab.swift
//  Pengu Track
//

import SwiftUI

// MARK: - Main Tab

enum MainTab: Hashable {
    case home, tasks, progress, profile
}

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel
    @State private var selected: MainTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selected {
                case .home:     HomeView()
                case .tasks:    TasksView()
                case .progress: ProgressDashboardView()
                case .profile:  ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selected: $selected)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
        }
        .onAppear {
            appState.applyAutoEnvironmentIfEnabled()
            penguinVM.recompute(from: habitsVM.tasks)
        }
    }
}

// MARK: - Custom Tab Bar

struct CustomTabBar: View {
    @Binding var selected: MainTab

    private let items: [(MainTab, String, String)] = [
        (.home, "house.fill", "Home"),
        (.tasks, "checklist", "Tasks"),
        (.progress, "chart.bar.fill", "Progress"),
        (.profile, "person.crop.circle", "Profile")
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.0) { item in
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        selected = item.0
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.1)
                            .font(.system(size: 18, weight: .semibold))
                        Text(item.2)
                            .font(IcyFont.body(11, weight: .semibold))
                    }
                    .foregroundColor(selected == item.0 ? IcyPalette.pure : IcyPalette.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(selected == item.0 ? IcyPalette.deepAccent : .clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(IcyPalette.pure.opacity(0.95))
                .shadow(color: IcyPalette.cold.opacity(0.25), radius: 20, x: 0, y: 8)
        )
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel
    @EnvironmentObject var authVM: AuthViewModel

    @State private var showAddTask = false
    @State private var showFocus = false
    @State private var showNotifications = false
    @State private var showStatusSheet = false

    private var todays: [HabitTask] {
        habitsVM.tasks(for: Date())
    }

    private var ratio: Double {
        habitsVM.completionRatio(for: Date())
    }

    var body: some View {
        ZStack {
            IcyBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Top bar
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(greeting)
                                .font(IcyFont.body(13, weight: .semibold))
                                .foregroundColor(IcyPalette.muted)
                            Text(authVM.user?.name ?? "Friend")
                                .font(IcyFont.display(22, weight: .bold))
                                .foregroundColor(IcyPalette.text)
                        }
                        Spacer()
                        Button {
                            showNotifications = true
                        } label: {
                            ZStack {
                                Circle().fill(IcyPalette.pure)
                                    .frame(width: 42, height: 42)
                                    .overlay(Circle().stroke(IcyPalette.line, lineWidth: 1))
                                Image(systemName: "bell.fill")
                                    .foregroundColor(IcyPalette.deepAccent)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 12)

                    // Penguin status hero card
                    PenguinHeroCard(showStatusSheet: $showStatusSheet, ratio: ratio)
                        .padding(.horizontal, 18)

                    // Quick actions row
                    HStack(spacing: 12) {
                        QuickActionTile(icon: "plus.circle.fill", title: "Add Task",
                                        color: IcyPalette.deepAccent) {
                            showAddTask = true
                        }
                        QuickActionTile(icon: "timer", title: "Focus",
                                        color: Color(hex: 0xA855F7)) {
                            showFocus = true
                        }
                        QuickActionTile(icon: "thermometer.medium", title: "Status",
                                        color: Color(hex: 0xF59E0B)) {
                            showStatusSheet = true
                        }
                    }
                    .padding(.horizontal, 18)

                    // Today's tasks
                    VStack(alignment: .leading, spacing: 12) {
                        IcySectionHeader(
                            title: "Today",
                            subtitle: "\(todays.filter { $0.isCompleted(on: Date()) }.count) of \(todays.count) completed"
                        )

                        if todays.isEmpty {
                            EmptyStateCard(
                                icon: "snowflake",
                                title: "No tasks for today",
                                subtitle: "Add a habit to keep your penguin warm.",
                                actionTitle: "Add a Task"
                            ) {
                                showAddTask = true
                            }
                        } else {
                            VStack(spacing: 10) {
                                ForEach(todays) { task in
                                    TaskRow(task: task) {
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                            habitsVM.toggleCompleted(task)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    // Streak / temperature mini cards
                    HStack(spacing: 12) {
                        MiniMetricCard(
                            icon: "thermometer.medium",
                            title: "Temperature",
                            value: "\(penguinVM.temperatureC)°C",
                            tint: IcyPalette.deepAccent
                        )
                        MiniMetricCard(
                            icon: "flame.fill",
                            title: "Best Streak",
                            value: "\(habitsVM.tasks.map { $0.currentStreak }.max() ?? 0) days",
                            tint: Color(hex: 0xF59E0B)
                        )
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 100)
                }
            }
        }
        .sheet(isPresented: $showAddTask) {
            AddEditTaskView(task: nil)
                .environmentObject(habitsVM)
                .environmentObject(NotificationsViewModel())
        }
        .sheet(isPresented: $showFocus) {
            FocusModeView()
                .environmentObject(habitsVM)
        }
        .sheet(isPresented: $showStatusSheet) {
            PenguinStatusSheet()
                .environmentObject(penguinVM)
                .environmentObject(habitsVM)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationsCenterView()
                .environmentObject(habitsVM)
                .environmentObject(NotificationsViewModel())
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "It's late, friend"
        }
    }
}

// MARK: - Penguin Hero Card

struct PenguinHeroCard: View {
    @EnvironmentObject var penguinVM: PenguinViewModel
    @Binding var showStatusSheet: Bool
    let ratio: Double

    var body: some View {
        IcyCard(padding: 20) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(IcyPalette.icy)
                        .frame(width: 150, height: 150)
                    PenguinView(mood: penguinVM.mood, stage: penguinVM.stage, size: 130)
                        .onTapGesture {
                            showStatusSheet = true
                        }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text(penguinVM.mood.emoji)
                        Text(penguinVM.mood.title)
                            .font(IcyFont.display(20, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                    }
                    Text(penguinVM.stage.title)
                        .font(IcyFont.body(12, weight: .semibold))
                        .foregroundColor(IcyPalette.pure)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(IcyPalette.deepAccent)
                        .clipShape(Capsule())

                    Text(penguinVM.mood.description)
                        .font(IcyFont.body(13))
                        .foregroundColor(IcyPalette.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    // Progress bar
                    VStack(alignment: .leading, spacing: 4) {
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(IcyPalette.icy)
                                .frame(height: 8)
                            GeometryReader { geo in
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(LinearGradient(
                                        colors: [IcyPalette.deepAccent, IcyPalette.accent],
                                        startPoint: .leading, endPoint: .trailing))
                                    .frame(width: geo.size.width * CGFloat(ratio), height: 8)
                            }
                            .frame(height: 8)
                        }
                        Text("\(Int(ratio * 100))% of today's care")
                            .font(IcyFont.body(11, weight: .semibold))
                            .foregroundColor(IcyPalette.muted)
                    }
                    .padding(.top, 4)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Quick Action

struct QuickActionTile: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(color)
                Text(title)
                    .font(IcyFont.body(13, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(IcyPalette.pure)
                    .shadow(color: IcyPalette.cold.opacity(0.18), radius: 10, x: 0, y: 6)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Task Row

struct TaskRow: View {
    let task: HabitTask
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .stroke(IcyPalette.line, lineWidth: 1.5)
                        .frame(width: 28, height: 28)
                    if task.isCompleted(on: Date()) {
                        Circle()
                            .fill(IcyPalette.success)
                            .frame(width: 28, height: 28)
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(IcyFont.body(15, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
                    .strikethrough(task.isCompleted(on: Date()))
                HStack(spacing: 6) {
                    Image(systemName: task.category.icon)
                        .font(.system(size: 10, weight: .bold))
                    Text(task.category.title)
                    Text("·")
                    Text(timeFormatter.string(from: task.time))
                }
                .font(IcyFont.body(11, weight: .medium))
                .foregroundColor(IcyPalette.muted)
            }
            Spacer()
            Text("🔥 \(task.currentStreak)")
                .font(IcyFont.body(12, weight: .semibold))
                .foregroundColor(IcyPalette.muted)
                .opacity(task.currentStreak > 0 ? 1 : 0.4)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(IcyPalette.pure)
                .shadow(color: IcyPalette.cold.opacity(0.12), radius: 8, x: 0, y: 4)
        )
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter(); f.timeStyle = .short
        return f
    }
}

// MARK: - Mini Metric

struct MiniMetricCard: View {
    let icon: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        IcyCard(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(tint.opacity(0.15))
                        .frame(width: 38, height: 38)
                    Image(systemName: icon)
                        .foregroundColor(tint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(IcyFont.body(12, weight: .medium))
                        .foregroundColor(IcyPalette.muted)
                    Text(value)
                        .font(IcyFont.display(16, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                }
                Spacer()
            }
        }
    }
}

// MARK: - Empty State

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let actionTitle: String?
    let action: (() -> Void)?

    var body: some View {
        IcyCard(padding: 22) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(IcyPalette.deepAccent)
                Text(title)
                    .font(IcyFont.display(16, weight: .bold))
                    .foregroundColor(IcyPalette.text)
                Text(subtitle)
                    .font(IcyFont.body(13))
                    .foregroundColor(IcyPalette.muted)
                    .multilineTextAlignment(.center)
                if let actionTitle = actionTitle, let action = action {
                    Button(actionTitle, action: action)
                        .buttonStyle(IcyPrimaryButtonStyle())
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}
