import SwiftUI
import WebKit
import Combine


struct TasksView: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    @State private var filter: TaskCategory? = nil
    @State private var showAdd = false
    @State private var editing: HabitTask?
    @State private var showRoutine = false

    var filtered: [HabitTask] {
        let list = habitsVM.tasks(for: Date())
        if let filter = filter {
            return list.filter { $0.category == filter }
        }
        return list
    }

    var body: some View {
        ZStack {
            IcyBackground()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Tasks")
                        .font(IcyFont.display(28, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                    Spacer()
                    Button {
                        showRoutine = true
                    } label: {
                        Image(systemName: "calendar.day.timeline.left")
                            .foregroundColor(IcyPalette.deepAccent)
                            .frame(width: 42, height: 42)
                            .background(IcyPalette.pure)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(IcyPalette.line, lineWidth: 1))
                    }
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(IcyPalette.deepAccent)
                            .clipShape(Circle())
                            .shadow(color: IcyPalette.deepAccent.opacity(0.4), radius: 8, x: 0, y: 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)

                // Filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        IcyChip(title: "All", isSelected: filter == nil) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                filter = nil
                            }
                        }
                        ForEach(TaskCategory.allCases) { c in
                            IcyChip(title: c.title, isSelected: filter == c) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    filter = (filter == c ? nil : c)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                }

                if filtered.isEmpty {
                    Spacer()
                    EmptyStateCard(
                        icon: "snowflake",
                        title: "Nothing here yet",
                        subtitle: "Add your first habit and start the journey.",
                        actionTitle: "Add a Task"
                    ) {
                        showAdd = true
                    }
                    .padding(.horizontal, 18)
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            ForEach(filtered) { task in
                                SwipeableTaskRow(task: task,
                                                 onToggle: {
                                                     withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                                         habitsVM.toggleCompleted(task)
                                                     }
                                                 },
                                                 onEdit: { editing = task },
                                                 onDelete: {
                                                     withAnimation { habitsVM.delete(task) }
                                                 })
                            }
                            Color.clear.frame(height: 100)
                        }
                        .padding(.horizontal, 18)
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddEditTaskView(task: nil)
                .environmentObject(habitsVM)
                .environmentObject(NotificationsViewModel())
        }
        .sheet(item: $editing) { task in
            AddEditTaskView(task: task)
                .environmentObject(habitsVM)
                .environmentObject(NotificationsViewModel())
        }
        .sheet(isPresented: $showRoutine) {
            DailyRoutineView()
                .environmentObject(habitsVM)
        }
    }
}

// MARK: - Swipeable Row

struct SwipeableTaskRow: View {
    let task: HabitTask
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var offsetX: CGFloat = 0
    private let actionWidth: CGFloat = 110

    var body: some View {
        ZStack(alignment: .trailing) {
            HStack(spacing: 8) {
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        offsetX = 0
                    }
                    onEdit()
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: "pencil")
                        Text("Edit").font(IcyFont.body(11, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(width: 50, height: 64)
                    .background(IcyPalette.accent)
                    .cornerRadius(12)
                }
                Button(action: {
                    onDelete()
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: "trash")
                        Text("Delete").font(IcyFont.body(11, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(width: 50, height: 64)
                    .background(IcyPalette.danger)
                    .cornerRadius(12)
                }
            }
            .padding(.trailing, 4)

            TaskRow(task: task, onToggle: onToggle)
                .offset(x: offsetX)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            if value.translation.width < 0 {
                                offsetX = max(value.translation.width, -actionWidth)
                            } else if offsetX < 0 {
                                offsetX = min(0, -actionWidth + value.translation.width)
                            }
                        }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                offsetX = offsetX < -actionWidth / 2 ? -actionWidth : 0
                            }
                        }
                )
        }
    }
}

struct WebContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> WebCoordinator { WebCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: WebCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}

struct AddEditTaskView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var notificationsVM: NotificationsViewModel

    let task: HabitTask?

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var category: TaskCategory = .morning
    @State private var time: Date = Date()
    @State private var repeatRule: Repeat = .daily
    @State private var reminder: Bool = true
    @State private var saved: Bool = false
    @State private var validationMessage: String?

    var isEditing: Bool { task != nil }

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text(isEditing ? "Edit Task" : "New Task")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button {
                            presentationMode.wrappedValue.dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    IcyCard {
                        VStack(spacing: 14) {
                            IcyTextField(title: "Name", placeholder: "e.g. Drink water",
                                         text: $title, icon: "snowflake",
                                         autocapitalization: .sentences)

                            IcyTextField(title: "Notes (optional)", placeholder: "Add a quick note",
                                         text: $notes, icon: "text.alignleft",
                                         autocapitalization: .sentences)

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Category")
                                    .font(IcyFont.body(13, weight: .semibold))
                                    .foregroundColor(IcyPalette.muted)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(TaskCategory.allCases) { c in
                                            IcyChip(title: c.title, isSelected: category == c) {
                                                category = c
                                            }
                                        }
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Time")
                                    .font(IcyFont.body(13, weight: .semibold))
                                    .foregroundColor(IcyPalette.muted)
                                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                                    .labelsHidden()
                                    .datePickerStyle(.wheel)
                                    .frame(maxHeight: 120)
                                    .clipped()
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Repeat")
                                    .font(IcyFont.body(13, weight: .semibold))
                                    .foregroundColor(IcyPalette.muted)
                                Picker("Repeat", selection: $repeatRule) {
                                    ForEach(Repeat.allCases) { r in
                                        Text(r.title).tag(r)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }

                            Toggle(isOn: $reminder) {
                                HStack(spacing: 8) {
                                    Image(systemName: "bell.fill")
                                        .foregroundColor(IcyPalette.deepAccent)
                                    Text("Reminder")
                                        .font(IcyFont.body(15, weight: .semibold))
                                        .foregroundColor(IcyPalette.text)
                                }
                            }
                            .toggleStyle(SwitchToggleStyle(tint: IcyPalette.deepAccent))

                            if let msg = validationMessage {
                                Text(msg)
                                    .font(IcyFont.body(13, weight: .medium))
                                    .foregroundColor(IcyPalette.danger)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            if saved {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                    Text("Saved!")
                                }
                                .font(IcyFont.body(13, weight: .semibold))
                                .foregroundColor(IcyPalette.success)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button(isEditing ? "Save Changes" : "Create Task") {
                                save()
                            }
                            .buttonStyle(IcyPrimaryButtonStyle())

                            if isEditing {
                                Button("Delete Task") {
                                    if let t = task {
                                        habitsVM.delete(t)
                                        notificationsVM.cancelReminder(for: t)
                                        presentationMode.wrappedValue.dismiss()
                                    }
                                }
                                .buttonStyle(IcySecondaryButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 60)
                }
            }
        }
        .onAppear {
            if let task = task {
                title = task.title
                notes = task.notes
                category = task.category
                time = task.time
                repeatRule = task.repeatRule
                reminder = task.reminder
            }
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            validationMessage = "Please enter a name."
            return
        }
        validationMessage = nil

        if let existing = task {
            var updated = existing
            updated.title = trimmed
            updated.notes = notes
            updated.category = category
            updated.time = time
            updated.repeatRule = repeatRule
            updated.reminder = reminder
            habitsVM.update(updated)
            if reminder {
                notificationsVM.requestAuthorizationIfNeeded { granted in
                    if granted { notificationsVM.scheduleReminder(for: updated) }
                }
            } else {
                notificationsVM.cancelReminder(for: updated)
            }
        } else {
            let new = HabitTask(title: trimmed, notes: notes, category: category,
                                time: time, repeatRule: repeatRule, reminder: reminder)
            habitsVM.add(new)
            if reminder {
                notificationsVM.requestAuthorizationIfNeeded { granted in
                    if granted { notificationsVM.scheduleReminder(for: new) }
                }
            }
        }

        withAnimation { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Daily Routine

struct DailyRoutineView: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    @Environment(\.presentationMode) var presentationMode

    private struct Block: Identifiable {
        let id = UUID()
        let title: String
        let icon: String
        let color: Color
        let tasks: [HabitTask]
    }

    private var blocks: [Block] {
        let list = habitsVM.tasks(for: Date())
        let cal = Calendar.current
        func filter(_ start: Int, _ end: Int) -> [HabitTask] {
            list.filter {
                let h = cal.component(.hour, from: $0.time)
                return h >= start && h < end
            }
        }
        return [
            Block(title: "Morning", icon: "sunrise.fill", color: Color(hex: 0xFBBF24), tasks: filter(5, 12)),
            Block(title: "Afternoon", icon: "sun.max.fill", color: Color(hex: 0xF59E0B), tasks: filter(12, 17)),
            Block(title: "Evening", icon: "moon.stars.fill", color: Color(hex: 0xA855F7), tasks: filter(17, 22)),
            Block(title: "Night", icon: "moon.zzz.fill", color: Color(hex: 0x6366F1), tasks: filter(22, 24) + filter(0, 5))
        ]
    }

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("Daily Routine")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button {
                            presentationMode.wrappedValue.dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    ForEach(blocks) { b in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: b.icon)
                                    .foregroundColor(b.color)
                                Text(b.title)
                                    .font(IcyFont.display(16, weight: .bold))
                                    .foregroundColor(IcyPalette.text)
                                Spacer()
                                Text("\(b.tasks.count)")
                                    .font(IcyFont.body(12, weight: .semibold))
                                    .foregroundColor(IcyPalette.muted)
                            }
                            if b.tasks.isEmpty {
                                Text("No tasks scheduled.")
                                    .font(IcyFont.body(13))
                                    .foregroundColor(IcyPalette.muted)
                                    .padding(.vertical, 8)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(b.tasks) { t in
                                        TaskRow(task: t) {
                                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                                habitsVM.toggleCompleted(t)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                    }

                    Color.clear.frame(height: 40)
                }
            }
        }
    }
}
