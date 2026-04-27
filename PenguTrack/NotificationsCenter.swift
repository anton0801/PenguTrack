//
//  NotificationsCenter.swift
//  Pengu Track
//
//  Notifications center: per-task reminder toggles + recent activity events.
//

import SwiftUI

struct NotificationsCenterView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var notifVM: NotificationsViewModel

    @State private var feedback: String?

    var body: some View {
        ZStack {
            IcyBackground()
            VStack(spacing: 14) {
                headerBar
                summaryCard
                ScrollView {
                    VStack(spacing: 14) {
                        remindersSection
                        recentEventsSection
                        Spacer(minLength: 60)
                    }
                    .padding(.horizontal, 16)
                }
            }
            if let f = feedback {
                feedbackBanner(text: f)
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
            Text("Notifications")
                .font(IcyFont.headline)
                .foregroundColor(IcyPalette.text)
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private var summaryCard: some View {
        IcyCard {
            VStack(spacing: 10) {
                HStack {
                    smallIcon("bell.badge.fill", tint: IcyPalette.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reminders")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                        Text(notifVM.notificationsEnabled
                             ? "\(activeReminderCount) active"
                             : "Disabled in Settings")
                            .font(IcyFont.caption)
                            .foregroundColor(IcyPalette.textMuted)
                    }
                    Spacer()
                    Toggle("", isOn: $notifVM.notificationsEnabled)
                        .labelsHidden()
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
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private var remindersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Task reminders")
                    .font(IcyFont.headline)
                    .foregroundColor(IcyPalette.text)
                Spacer()
                if !habitsVM.tasks.isEmpty {
                    Button(action: enableAll) {
                        Text("All on")
                            .font(IcyFont.caption.weight(.semibold))
                            .foregroundColor(IcyPalette.accent)
                    }
                    Button(action: disableAll) {
                        Text("All off")
                            .font(IcyFont.caption.weight(.semibold))
                            .foregroundColor(IcyPalette.textMuted)
                    }
                }
            }

            if habitsVM.tasks.isEmpty {
                IcyCard {
                    VStack(spacing: 8) {
                        Image(systemName: "tray")
                            .font(.system(size: 28))
                            .foregroundColor(IcyPalette.textMuted)
                        Text("No tasks yet")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                        Text("Add a task and a reminder will appear here.")
                            .font(IcyFont.caption)
                            .foregroundColor(IcyPalette.textMuted)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 6)
                }
            } else {
                IcyCard {
                    VStack(spacing: 0) {
                        ForEach(Array(habitsVM.tasks.enumerated()), id: \.element.id) { idx, task in
                            ReminderRow(
                                task: task,
                                disabled: !notifVM.notificationsEnabled,
                                onToggle: { toggle(task) }
                            )
                            if idx < habitsVM.tasks.count - 1 {
                                Divider().padding(.leading, 50)
                            }
                        }
                    }
                }
            }
        }
    }

    private var recentEventsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent activity")
                    .font(IcyFont.headline)
                    .foregroundColor(IcyPalette.text)
                Spacer()
                Text("\(habitsVM.events.count)")
                    .font(IcyFont.caption.weight(.semibold))
                    .foregroundColor(IcyPalette.textMuted)
            }

            if habitsVM.events.isEmpty {
                IcyCard {
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 28))
                            .foregroundColor(IcyPalette.textMuted)
                        Text("Nothing here yet")
                            .font(IcyFont.bodyText.weight(.semibold))
                            .foregroundColor(IcyPalette.text)
                        Text("Activity will appear as you complete tasks.")
                            .font(IcyFont.caption)
                            .foregroundColor(IcyPalette.textMuted)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 6)
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(habitsVM.events.prefix(8)) { event in
                        eventRow(event)
                    }
                }
            }
        }
    }

    private func eventRow(_ event: ActivityEvent) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(event.tint.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: event.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(event.tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(IcyFont.bodyText.weight(.semibold))
                    .foregroundColor(IcyPalette.text)
                Text(event.subtitle)
                    .font(IcyFont.caption)
                    .foregroundColor(IcyPalette.textMuted)
                    .lineLimit(1)
            }
            Spacer()
            Text(relative(event.timestamp))
                .font(IcyFont.caption)
                .foregroundColor(IcyPalette.textMuted)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.85))
                .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 2)
        )
    }

    // MARK: helpers

    private var activeReminderCount: Int {
        habitsVM.tasks.filter { $0.reminder }.count
    }

    private func smallIcon(_ name: String, tint: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10).fill(tint.opacity(0.18))
                .frame(width: 36, height: 36)
            Image(systemName: name)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(tint)
        }
    }

    private func toggle(_ task: HabitTask) {
        var updated = task
        updated.reminder.toggle()
        habitsVM.update(updated)
        if updated.reminder && notifVM.notificationsEnabled {
            notifVM.requestAuthorizationIfNeeded()
            notifVM.scheduleReminder(for: updated)
            flash("Reminder on")
        } else {
            notifVM.cancelReminder(for: updated)
            if updated.reminder { flash("Enable Notifications first") }
            else { flash("Reminder off") }
        }
    }

    private func enableAll() {
        for var t in habitsVM.tasks where !t.reminder {
            t.reminder = true
            habitsVM.update(t)
            if notifVM.notificationsEnabled {
                notifVM.scheduleReminder(for: t)
            }
        }
        if notifVM.notificationsEnabled {
            notifVM.requestAuthorizationIfNeeded()
        }
        flash("All reminders on")
    }

    private func disableAll() {
        for var t in habitsVM.tasks where t.reminder {
            t.reminder = false
            habitsVM.update(t)
            notifVM.cancelReminder(for: t)
        }
        flash("All reminders off")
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { feedback = nil }
        }
    }

    private func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: date, relativeTo: Date())
    }
}

private struct ReminderRow: View {
    let task: HabitTask
    let disabled: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(task.category.tint.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: task.category.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(task.category.tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(IcyFont.bodyText.weight(.semibold))
                    .foregroundColor(IcyPalette.text)
                    .lineLimit(1)
                Text(timeString)
                    .font(IcyFont.caption)
                    .foregroundColor(IcyPalette.textMuted)
            }
            Spacer()
            Button(action: onToggle) {
                Image(systemName: task.reminder ? "bell.fill" : "bell.slash")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(task.reminder ? IcyPalette.accent : IcyPalette.textMuted)
                    .padding(8)
                    .background(Circle().fill(
                        (task.reminder ? IcyPalette.accent : IcyPalette.textMuted).opacity(0.15)
                    ))
            }
            .buttonStyle(PlainButtonStyle())
            .opacity(disabled ? 0.45 : 1.0)
            .disabled(disabled)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
    }

    private var timeString: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return "\(f.string(from: task.time)) · \(task.repeatRule.title)"
    }
}
