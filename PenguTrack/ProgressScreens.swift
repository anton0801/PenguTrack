import SwiftUI

// MARK: - Progress Dashboard

struct ProgressDashboardView: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel

    @State private var section: Section = .overview

    enum Section: String, CaseIterable, Identifiable {
        case overview = "Overview"
        case habits = "Habits"
        case calendar = "Calendar"
        case stats = "Stats"
        var id: String { rawValue }
    }

    var body: some View {
        ZStack {
            IcyBackground()
            VStack(spacing: 0) {
                HStack {
                    Text("Progress")
                        .font(IcyFont.display(28, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)

                Picker("Section", selection: $section) {
                    ForEach(Section.allCases) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        switch section {
                        case .overview: OverviewSection()
                        case .habits:   HabitTrackerSection()
                        case .calendar: CalendarSection()
                        case .stats:    StatsSection()
                        }
                        Color.clear.frame(height: 100)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
                }
            }
        }
    }
}

// MARK: - Overview

struct OverviewSection: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    @EnvironmentObject var penguinVM: PenguinViewModel

    var totalCompletions: Int { habitsVM.totalCompletionsLast(days: 365) }
    var weekCompletions: Int { habitsVM.totalCompletionsLast(days: 7) }
    var todayRatio: Double { habitsVM.completionRatio(for: Date()) }
    var bestStreak: Int { habitsVM.tasks.map { $0.currentStreak }.max() ?? 0 }

    var body: some View {
        VStack(spacing: 16) {
            // XP Card
            IcyCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Total XP")
                                .font(IcyFont.body(12, weight: .semibold))
                                .foregroundColor(IcyPalette.muted)
                            Text("\(habitsVM.totalXP())")
                                .font(IcyFont.display(34, weight: .bold))
                                .foregroundColor(IcyPalette.text)
                        }
                        Spacer()
                        PenguinView(mood: penguinVM.mood, stage: penguinVM.stage, size: 80, animated: false)
                    }
                    EvolutionProgressBar(stage: penguinVM.stage, xp: habitsVM.totalXP())
                }
            }

            HStack(spacing: 12) {
                MiniMetricCard(icon: "flame.fill", title: "Best Streak",
                               value: "\(bestStreak) days", tint: Color(hex: 0xF59E0B))
                MiniMetricCard(icon: "checkmark.seal.fill", title: "Week Done",
                               value: "\(weekCompletions)", tint: IcyPalette.success)
            }

            HStack(spacing: 12) {
                MiniMetricCard(icon: "percent", title: "Today",
                               value: "\(Int(todayRatio * 100))%", tint: IcyPalette.deepAccent)
                MiniMetricCard(icon: "star.fill", title: "All-time",
                               value: "\(totalCompletions)", tint: Color(hex: 0xA855F7))
            }

            // Last 7 days bar chart
            IcyCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Last 7 days")
                        .font(IcyFont.display(16, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                    WeeklyBarChart()
                }
            }
        }
    }
}

struct EvolutionProgressBar: View {
    let stage: PenguinStage
    let xp: Int

    var nextStage: PenguinStage? {
        let next = stage.rawValue + 1
        return PenguinStage(rawValue: next)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(stage.title)
                    .font(IcyFont.body(12, weight: .semibold))
                    .foregroundColor(IcyPalette.deepAccent)
                Spacer()
                if let next = nextStage {
                    Text("→ \(next.title) (\(next.threshold) XP)")
                        .font(IcyFont.body(11, weight: .semibold))
                        .foregroundColor(IcyPalette.muted)
                } else {
                    Text("Max stage")
                        .font(IcyFont.body(11, weight: .semibold))
                        .foregroundColor(IcyPalette.muted)
                }
            }
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6).fill(IcyPalette.icy).frame(height: 8)
                GeometryReader { geo in
                    let progress: Double = {
                        if let next = nextStage {
                            let span = next.threshold - stage.threshold
                            return span <= 0 ? 0 : Double(xp - stage.threshold) / Double(span)
                        }
                        return 1
                    }()
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(colors: [IcyPalette.deepAccent, IcyPalette.accent],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(min(max(progress, 0), 1)), height: 8)
                }
                .frame(height: 8)
            }
        }
    }
}

struct PenguTrackWebView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                WebContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: IgluKey.pushURL)
        let stored = UserDefaults.standard.string(forKey: IgluKey.address) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: IgluKey.pushURL) }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: IgluKey.pushURL), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: IgluKey.pushURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct WeeklyBarChart: View {
    @EnvironmentObject var habitsVM: HabitsViewModel

    private var data: [(label: String, value: Int)] {
        let cal = Calendar.current
        let today = Date()
        let f = DateFormatter(); f.dateFormat = "EEE"
        var arr: [(String, Int)] = []
        for i in stride(from: 6, through: 0, by: -1) {
            if let d = cal.date(byAdding: .day, value: -i, to: today) {
                let count = habitsVM.tasks(for: d).filter { $0.isCompleted(on: d) }.count
                arr.append((f.string(from: d), count))
            }
        }
        return arr
    }

    var body: some View {
        let maxVal = max(data.map { $0.value }.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 6) {
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(IcyPalette.icy)
                            .frame(height: 100)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(LinearGradient(colors: [IcyPalette.deepAccent, IcyPalette.accent],
                                                 startPoint: .top, endPoint: .bottom))
                            .frame(height: CGFloat(Double(item.value) / Double(maxVal)) * 100)
                    }
                    Text(item.label)
                        .font(IcyFont.body(10, weight: .semibold))
                        .foregroundColor(IcyPalette.muted)
                    Text("\(item.value)")
                        .font(IcyFont.body(10, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - Habit Tracker

struct HabitTrackerSection: View {
    @EnvironmentObject var habitsVM: HabitsViewModel

    var body: some View {
        VStack(spacing: 12) {
            ForEach(habitsVM.tasks) { task in
                HabitTrackerRow(task: task)
            }
            if habitsVM.tasks.isEmpty {
                EmptyStateCard(icon: "list.bullet.rectangle.portrait",
                               title: "No habits yet",
                               subtitle: "Add a habit to see its 30-day grid here.",
                               actionTitle: nil, action: nil)
            }
        }
    }
}

struct HabitTrackerRow: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    let task: HabitTask

    var body: some View {
        IcyCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: task.category.icon)
                            .foregroundColor(IcyPalette.deepAccent)
                        Text(task.title)
                            .font(IcyFont.display(15, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                    }
                    Spacer()
                    Text("🔥 \(task.currentStreak)")
                        .font(IcyFont.body(12, weight: .semibold))
                        .foregroundColor(IcyPalette.muted)
                }

                // 30-day grid
                let cal = Calendar.current
                let today = Date()
                let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 10)
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(0..<30, id: \.self) { i in
                        let day = cal.date(byAdding: .day, value: -(29 - i), to: today)!
                        let done = task.isCompleted(on: day)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(done ? IcyPalette.deepAccent : IcyPalette.icy)
                            .frame(height: 18)
                    }
                }

                Text("Last 30 days · \(task.recentCompletionCount(days: 30)) completed")
                    .font(IcyFont.body(11, weight: .medium))
                    .foregroundColor(IcyPalette.muted)
            }
        }
    }
}

// MARK: - Calendar

struct CalendarSection: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    @State private var selectedDate: Date = Date()
    @State private var monthAnchor: Date = Date()

    var body: some View {
        VStack(spacing: 12) {
            IcyCard {
                VStack(spacing: 12) {
                    HStack {
                        Button {
                            if let d = Calendar.current.date(byAdding: .month, value: -1, to: monthAnchor) {
                                monthAnchor = d
                            }
                        } label: {
                            Image(systemName: "chevron.left").foregroundColor(IcyPalette.deepAccent)
                        }
                        Spacer()
                        Text(monthFormatter.string(from: monthAnchor))
                            .font(IcyFont.display(16, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button {
                            if let d = Calendar.current.date(byAdding: .month, value: 1, to: monthAnchor) {
                                monthAnchor = d
                            }
                        } label: {
                            Image(systemName: "chevron.right").foregroundColor(IcyPalette.deepAccent)
                        }
                    }

                    let weekdaySymbols = Calendar.current.shortStandaloneWeekdaySymbols
                    HStack {
                        ForEach(weekdaySymbols, id: \.self) { sym in
                            Text(sym)
                                .font(IcyFont.body(11, weight: .semibold))
                                .foregroundColor(IcyPalette.muted)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    let cells = monthCells(for: monthAnchor)
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(cells) { cell in
                            CalendarCell(cell: cell, selected: isSameDay(cell.date, selectedDate))
                                .onTapGesture {
                                    if cell.inMonth { selectedDate = cell.date }
                                }
                        }
                    }
                }
            }

            // Tasks for selected date
            VStack(alignment: .leading, spacing: 8) {
                Text(dayFormatter.string(from: selectedDate))
                    .font(IcyFont.display(16, weight: .bold))
                    .foregroundColor(IcyPalette.text)
                let dayTasks = habitsVM.tasks(for: selectedDate)
                if dayTasks.isEmpty {
                    Text("No habits scheduled.")
                        .font(IcyFont.body(13))
                        .foregroundColor(IcyPalette.muted)
                } else {
                    VStack(spacing: 8) {
                        ForEach(dayTasks) { t in
                            HStack(spacing: 10) {
                                Image(systemName: t.isCompleted(on: selectedDate) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(t.isCompleted(on: selectedDate) ? IcyPalette.success : IcyPalette.line)
                                Text(t.title)
                                    .font(IcyFont.body(14, weight: .medium))
                                    .foregroundColor(IcyPalette.text)
                                Spacer()
                            }
                            .padding(12)
                            .background(IcyPalette.pure)
                            .cornerRadius(12)
                        }
                    }
                }
            }
        }
    }

    struct CalendarCellModel: Identifiable {
        let id = UUID()
        let date: Date
        let inMonth: Bool
        let ratio: Double
    }

    private func monthCells(for anchor: Date) -> [CalendarCellModel] {
        let cal = Calendar.current
        guard let interval = cal.dateInterval(of: .month, for: anchor) else { return [] }
        let firstWeekday = cal.component(.weekday, from: interval.start)
        let leading = (firstWeekday - cal.firstWeekday + 7) % 7

        var cells: [CalendarCellModel] = []
        for i in 0..<leading {
            if let d = cal.date(byAdding: .day, value: -(leading - i), to: interval.start) {
                cells.append(CalendarCellModel(date: d, inMonth: false,
                                               ratio: habitsVM.completionRatio(for: d)))
            }
        }
        let daysInMonth = cal.range(of: .day, in: .month, for: interval.start)?.count ?? 30
        for i in 0..<daysInMonth {
            if let d = cal.date(byAdding: .day, value: i, to: interval.start) {
                cells.append(CalendarCellModel(date: d, inMonth: true,
                                               ratio: habitsVM.completionRatio(for: d)))
            }
        }
        while cells.count % 7 != 0 {
            if let last = cells.last,
               let d = cal.date(byAdding: .day, value: 1, to: last.date) {
                cells.append(CalendarCellModel(date: d, inMonth: false,
                                               ratio: habitsVM.completionRatio(for: d)))
            } else { break }
        }
        return cells
    }

    private func isSameDay(_ a: Date, _ b: Date) -> Bool {
        Calendar.current.isDate(a, inSameDayAs: b)
    }

    private var monthFormatter: DateFormatter {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f
    }
    private var dayFormatter: DateFormatter {
        let f = DateFormatter(); f.dateStyle = .full; return f
    }

    struct CalendarCell: View {
        
        let cell: CalendarSection.CalendarCellModel
        let selected: Bool
        
        var body: some View {
            let day = Calendar.current.component(.day, from: cell.date)
            VStack(spacing: 2) {
                Text("\(day)")
                    .font(IcyFont.body(12, weight: .semibold))
                    .foregroundColor(cell.inMonth ? IcyPalette.text : IcyPalette.muted.opacity(0.5))
                Circle()
                    .fill(cell.ratio > 0 ? IcyPalette.deepAccent.opacity(0.3 + cell.ratio * 0.7) : .clear)
                    .frame(width: 6, height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(selected ? IcyPalette.icy : .clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(selected ? IcyPalette.deepAccent : .clear, lineWidth: 1.5)
                    )
            )
        }
    }
}

// MARK: - Stats

struct StatsSection: View {
    @EnvironmentObject var habitsVM: HabitsViewModel

    var byCategory: [(TaskCategory, Int)] {
        var dict: [TaskCategory: Int] = [:]
        for t in habitsVM.tasks {
            let count = t.completion.values.filter { $0 }.count
            dict[t.category, default: 0] += count
        }
        return TaskCategory.allCases.map { ($0, dict[$0] ?? 0) }
    }

    var body: some View {
        VStack(spacing: 16) {
            IcyCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Last 30 days")
                        .font(IcyFont.display(16, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                    MonthlyLine()
                }
            }

            IcyCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("By category")
                        .font(IcyFont.display(16, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                    let maxV = max(byCategory.map { $0.1 }.max() ?? 1, 1)
                    VStack(spacing: 10) {
                        ForEach(byCategory, id: \.0) { (cat, count) in
                            HStack(spacing: 10) {
                                Image(systemName: cat.icon)
                                    .frame(width: 20)
                                    .foregroundColor(IcyPalette.deepAccent)
                                Text(cat.title)
                                    .font(IcyFont.body(13, weight: .semibold))
                                    .foregroundColor(IcyPalette.text)
                                    .frame(width: 80, alignment: .leading)
                                ZStack(alignment: .leading) {
                                    Capsule().fill(IcyPalette.icy).frame(height: 10)
                                    GeometryReader { geo in
                                        Capsule()
                                            .fill(LinearGradient(colors: [IcyPalette.deepAccent, IcyPalette.accent],
                                                                 startPoint: .leading, endPoint: .trailing))
                                            .frame(width: geo.size.width * CGFloat(Double(count) / Double(maxV)),
                                                   height: 10)
                                    }
                                    .frame(height: 10)
                                }
                                Text("\(count)")
                                    .font(IcyFont.body(12, weight: .bold))
                                    .foregroundColor(IcyPalette.muted)
                                    .frame(width: 30, alignment: .trailing)
                            }
                        }
                    }
                }
            }

            IcyCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Habit insights")
                        .font(IcyFont.display(16, weight: .bold))
                        .foregroundColor(IcyPalette.text)
                    insightRow("Total habits", "\(habitsVM.tasks.count)")
                    insightRow("Active reminders", "\(habitsVM.tasks.filter { $0.reminder }.count)")
                    insightRow("Best streak", "\(habitsVM.tasks.map { $0.currentStreak }.max() ?? 0) days")
                    insightRow("Total completions", "\(habitsVM.totalCompletionsLast(days: 365))")
                }
            }
        }
    }

    @ViewBuilder
    private func insightRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(IcyFont.body(13)).foregroundColor(IcyPalette.muted)
            Spacer()
            Text(value).font(IcyFont.body(14, weight: .bold)).foregroundColor(IcyPalette.text)
        }
        .padding(.vertical, 4)
    }
}

struct MonthlyLine: View {
    @EnvironmentObject var habitsVM: HabitsViewModel

    var data: [Int] {
        let cal = Calendar.current
        let today = Date()
        var arr: [Int] = []
        for i in stride(from: 29, through: 0, by: -1) {
            if let d = cal.date(byAdding: .day, value: -i, to: today) {
                arr.append(habitsVM.tasks(for: d).filter { $0.isCompleted(on: d) }.count)
            }
        }
        return arr
    }

    var body: some View {
        let pts = data
        let maxV = max(pts.max() ?? 1, 1)
        GeometryReader { geo in
            ZStack {
                Path { p in
                    guard !pts.isEmpty else { return }
                    let stepX = geo.size.width / CGFloat(max(pts.count - 1, 1))
                    for (i, v) in pts.enumerated() {
                        let x = CGFloat(i) * stepX
                        let y = geo.size.height - (CGFloat(v) / CGFloat(maxV)) * geo.size.height
                        if i == 0 { p.move(to: CGPoint(x: x, y: y)) }
                        else { p.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(IcyPalette.deepAccent, lineWidth: 2)

                Path { p in
                    guard !pts.isEmpty else { return }
                    let stepX = geo.size.width / CGFloat(max(pts.count - 1, 1))
                    p.move(to: CGPoint(x: 0, y: geo.size.height))
                    for (i, v) in pts.enumerated() {
                        let x = CGFloat(i) * stepX
                        let y = geo.size.height - (CGFloat(v) / CGFloat(maxV)) * geo.size.height
                        p.addLine(to: CGPoint(x: x, y: y))
                    }
                    p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                    p.closeSubpath()
                }
                .fill(LinearGradient(colors: [IcyPalette.accent.opacity(0.4), .clear],
                                     startPoint: .top, endPoint: .bottom))
            }
        }
        .frame(height: 110)
    }
}

// MARK: - Penguin Status Sheet

struct PenguinStatusSheet: View {
    @EnvironmentObject var penguinVM: PenguinViewModel
    @EnvironmentObject var habitsVM: HabitsViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var showRewards = false
    @State private var showEvolution = false
    @State private var showEnvironment = false

    var body: some View {
        ZStack {
            IcyBackground()

            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Text("Penguin Status")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button { presentationMode.wrappedValue.dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    // Big penguin
                    ZStack {
                        Circle().fill(IcyPalette.pure).frame(width: 280, height: 280)
                            .shadow(color: IcyPalette.cold.opacity(0.3), radius: 20, x: 0, y: 8)
                        PenguinView(mood: penguinVM.mood, stage: penguinVM.stage, size: 220)
                    }

                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            Text(penguinVM.mood.emoji)
                                .font(.system(size: 24))
                            Text(penguinVM.mood.title)
                                .font(IcyFont.display(24, weight: .bold))
                                .foregroundColor(IcyPalette.text)
                        }
                        Text(penguinVM.stage.title)
                            .font(IcyFont.body(13, weight: .semibold))
                            .foregroundColor(IcyPalette.pure)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(IcyPalette.deepAccent)
                            .clipShape(Capsule())
                        Text(penguinVM.mood.description)
                            .font(IcyFont.body(14))
                            .foregroundColor(IcyPalette.muted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 30)
                    }

                    // Temperature thermometer
                    IcyCard {
                        VStack(spacing: 10) {
                            HStack {
                                Image(systemName: "thermometer.medium")
                                    .foregroundColor(IcyPalette.deepAccent)
                                Text("Temperature")
                                    .font(IcyFont.body(13, weight: .semibold))
                                    .foregroundColor(IcyPalette.muted)
                                Spacer()
                                Text("\(penguinVM.temperatureC)°C")
                                    .font(IcyFont.display(20, weight: .bold))
                                    .foregroundColor(IcyPalette.text)
                            }
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(LinearGradient(colors: [
                                        Color(hex: 0x60A5FA), Color(hex: 0xBAE6FD), Color(hex: 0xFCD34D)
                                    ], startPoint: .leading, endPoint: .trailing))
                                    .frame(height: 12)
                                let progress = (Double(penguinVM.temperatureC) + 20) / 40 // -20…20°C
                                Circle()
                                    .fill(IcyPalette.pure)
                                    .frame(width: 16, height: 16)
                                    .overlay(Circle().stroke(IcyPalette.deepAccent, lineWidth: 2))
                                    .padding(.leading, max(0, CGFloat(progress) * (UIScreen.main.bounds.width - 80)))
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    // Action grid
                    VStack(spacing: 10) {
                        Button { showRewards = true } label: {
                            actionRow(icon: "star.fill", title: "Rewards",
                                      subtitle: "\(penguinVM.rewards.filter { $0.isUnlocked }.count) of \(penguinVM.rewards.count) unlocked",
                                      color: Color(hex: 0xF59E0B))
                        }.buttonStyle(.plain)

                        Button { showEvolution = true } label: {
                            actionRow(icon: "sparkles", title: "Evolution",
                                      subtitle: "Stage: \(penguinVM.stage.title)",
                                      color: Color(hex: 0xA855F7))
                        }.buttonStyle(.plain)

                        Button { showEnvironment = true } label: {
                            actionRow(icon: "snowflake", title: "Environment",
                                      subtitle: "Customize your penguin's world",
                                      color: IcyPalette.deepAccent)
                        }.buttonStyle(.plain)
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 30)
                }
            }
        }
        .sheet(isPresented: $showRewards) {
            RewardsView().environmentObject(penguinVM)
        }
        .sheet(isPresented: $showEvolution) {
            EvolutionView().environmentObject(penguinVM).environmentObject(habitsVM)
        }
        .sheet(isPresented: $showEnvironment) {
            EnvironmentView()
        }
    }

    @ViewBuilder
    private func actionRow(icon: String, title: String, subtitle: String, color: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 44, height: 44)
                Image(systemName: icon).foregroundColor(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(IcyFont.body(15, weight: .semibold))
                    .foregroundColor(IcyPalette.text)
                Text(subtitle).font(IcyFont.body(12))
                    .foregroundColor(IcyPalette.muted)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(IcyPalette.muted)
        }
        .padding(14)
        .background(IcyPalette.pure)
        .cornerRadius(16)
        .shadow(color: IcyPalette.cold.opacity(0.12), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Rewards

struct RewardsView: View {
    @EnvironmentObject var penguinVM: PenguinViewModel
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        Text("Rewards")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button { presentationMode.wrappedValue.dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(penguinVM.rewards) { r in
                            RewardCard(reward: r)
                        }
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 30)
                }
            }
        }
    }
}

struct RewardCard: View {
    let reward: Reward
    var body: some View {
        IcyCard(padding: 14) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(reward.isUnlocked ? Color(hex: 0xFEF3C7) : IcyPalette.icy)
                        .frame(width: 60, height: 60)
                    Image(systemName: reward.icon)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(reward.isUnlocked ? Color(hex: 0xF59E0B) : IcyPalette.muted)
                }
                Text(reward.title)
                    .font(IcyFont.body(13, weight: .bold))
                    .foregroundColor(IcyPalette.text)
                    .multilineTextAlignment(.center)
                Text(reward.isUnlocked ? "Unlocked" : "\(reward.requiredXP) XP")
                    .font(IcyFont.body(11, weight: .semibold))
                    .foregroundColor(reward.isUnlocked ? IcyPalette.success : IcyPalette.muted)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(reward.isUnlocked ? IcyPalette.success.opacity(0.15) : IcyPalette.icy)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity)
            .opacity(reward.isUnlocked ? 1 : 0.7)
        }
    }
}

// MARK: - Evolution

struct EvolutionView: View {
    @EnvironmentObject var penguinVM: PenguinViewModel
    @EnvironmentObject var habitsVM: HabitsViewModel
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        Text("Evolution")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button { presentationMode.wrappedValue.dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    IcyCard {
                        VStack(spacing: 12) {
                            PenguinView(mood: penguinVM.mood, stage: penguinVM.stage, size: 160)
                            Text("Current: \(penguinVM.stage.title)")
                                .font(IcyFont.display(18, weight: .bold))
                                .foregroundColor(IcyPalette.text)
                            EvolutionProgressBar(stage: penguinVM.stage, xp: habitsVM.totalXP())
                        }
                    }
                    .padding(.horizontal, 18)

                    VStack(spacing: 10) {
                        ForEach(PenguinStage.allCases, id: \.self) { s in
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(s == penguinVM.stage ? IcyPalette.deepAccent : IcyPalette.icy)
                                        .frame(width: 46, height: 46)
                                    Text("\(s.rawValue + 1)")
                                        .font(IcyFont.body(15, weight: .bold))
                                        .foregroundColor(s == penguinVM.stage ? .white : IcyPalette.text)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.title)
                                        .font(IcyFont.body(15, weight: .bold))
                                        .foregroundColor(IcyPalette.text)
                                    Text("Unlocks at \(s.threshold) XP")
                                        .font(IcyFont.body(12))
                                        .foregroundColor(IcyPalette.muted)
                                }
                                Spacer()
                                if habitsVM.totalXP() >= s.threshold {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundColor(IcyPalette.success)
                                } else {
                                    Image(systemName: "lock.fill")
                                        .foregroundColor(IcyPalette.muted)
                                }
                            }
                            .padding(14)
                            .background(IcyPalette.pure)
                            .cornerRadius(14)
                        }
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 30)
                }
            }
        }
    }
}

// MARK: - Environment

struct EnvironmentView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        Text("Environment")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button { presentationMode.wrappedValue.dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    IcyCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Toggle(isOn: $appState.autoEnvByTime) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Auto by time of day")
                                        .font(IcyFont.body(15, weight: .semibold))
                                        .foregroundColor(IcyPalette.text)
                                    Text("Snow in morning, ice midday, aurora evening, night late.")
                                        .font(IcyFont.body(12))
                                        .foregroundColor(IcyPalette.muted)
                                }
                            }
                            .toggleStyle(SwitchToggleStyle(tint: IcyPalette.deepAccent))
                            .onChange(of: appState.autoEnvByTime) { _ in
                                appState.applyAutoEnvironmentIfEnabled()
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(EnvironmentScene.allCases, id: \.self) { env in
                            Button {
                                appState.autoEnvByTime = false
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    appState.environmentScene = env
                                }
                            } label: {
                                VStack(spacing: 10) {
                                    ZStack {
                                        IcyPalette.bgGradient(for: env)
                                            .frame(height: 100)
                                            .cornerRadius(14)
                                        if env == .night {
                                            ForEach(0..<6, id: \.self) { _ in
                                                Circle().fill(.white.opacity(0.6))
                                                    .frame(width: 3, height: 3)
                                                    .offset(x: CGFloat.random(in: -60...60),
                                                            y: CGFloat.random(in: -30...30))
                                            }
                                        } else {
                                            ForEach(0..<8, id: \.self) { _ in
                                                Image(systemName: "snowflake")
                                                    .foregroundColor(.white.opacity(0.6))
                                                    .font(.system(size: 8))
                                                    .offset(x: CGFloat.random(in: -60...60),
                                                            y: CGFloat.random(in: -30...30))
                                            }
                                        }
                                    }
                                    Text(env.rawValue)
                                        .font(IcyFont.body(13, weight: .semibold))
                                        .foregroundColor(IcyPalette.text)
                                }
                                .padding(10)
                                .background(IcyPalette.pure)
                                .cornerRadius(18)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18)
                                        .stroke(appState.environmentScene == env ? IcyPalette.deepAccent : .clear,
                                                lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 30)
                }
            }
        }
    }
}

// MARK: - Focus Mode + Timer

struct FocusModeView: View {
    @EnvironmentObject var habitsVM: HabitsViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var totalSeconds: Int = 25 * 60
    @State private var remaining: Int = 25 * 60
    @State private var running: Bool = false
    @State private var timer: Timer?
    @State private var sessionsCompleted: Int = 0
    @State private var selectedDuration: Int = 25

    private let presets = [10, 15, 25, 45, 60]

    var body: some View {
        ZStack {
            IcyBackground()
            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Text("Focus Mode")
                            .font(IcyFont.display(26, weight: .bold))
                            .foregroundColor(IcyPalette.text)
                        Spacer()
                        Button { stop(); presentationMode.wrappedValue.dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    // Timer ring
                    ZStack {
                        Circle()
                            .stroke(IcyPalette.icy, lineWidth: 14)
                            .frame(width: 240, height: 240)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(LinearGradient(colors: [IcyPalette.deepAccent, IcyPalette.accent],
                                                   startPoint: .top, endPoint: .bottom),
                                    style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .frame(width: 240, height: 240)
                            .rotationEffect(.degrees(-90))
                            .animation(.linear(duration: 0.4), value: remaining)
                        VStack(spacing: 6) {
                            Text(timeString)
                                .font(IcyFont.display(46, weight: .bold))
                                .foregroundColor(IcyPalette.text)
                            Text(running ? "Stay focused" : "Tap start to begin")
                                .font(IcyFont.body(13, weight: .medium))
                                .foregroundColor(IcyPalette.muted)
                        }
                    }
                    .padding(.top, 10)

                    // Presets
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(presets, id: \.self) { p in
                                IcyChip(title: "\(p) min", isSelected: selectedDuration == p) {
                                    if !running {
                                        selectedDuration = p
                                        totalSeconds = p * 60
                                        remaining = totalSeconds
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                    }

                    HStack(spacing: 12) {
                        Button(running ? "Pause" : "Start") {
                            if running { pause() } else { start() }
                        }
                        .buttonStyle(IcyPrimaryButtonStyle(icon: running ? "pause.fill" : "play.fill"))

                        Button("Reset") {
                            stop()
                            remaining = totalSeconds
                        }
                        .buttonStyle(IcySecondaryButtonStyle())
                    }
                    .padding(.horizontal, 18)

                    IcyCard {
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(IcyPalette.success)
                            Text("Sessions today")
                                .font(IcyFont.body(13, weight: .semibold))
                                .foregroundColor(IcyPalette.muted)
                            Spacer()
                            Text("\(sessionsCompleted)")
                                .font(IcyFont.display(18, weight: .bold))
                                .foregroundColor(IcyPalette.text)
                        }
                    }
                    .padding(.horizontal, 18)

                    Color.clear.frame(height: 30)
                }
            }
        }
        .onDisappear { stop() }
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1 - Double(remaining) / Double(totalSeconds)
    }
    var timeString: String {
        let m = remaining / 60, s = remaining % 60
        return String(format: "%02d:%02d", m, s)
    }
    func start() {
        running = true
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if remaining > 0 { remaining -= 1 }
            else {
                stop()
                sessionsCompleted += 1
                habitsVM.log(.focusSession,
                             title: "Focus session completed",
                             subtitle: "\(selectedDuration) minutes")
                remaining = totalSeconds
            }
        }
    }
    func pause() {
        running = false
        timer?.invalidate()
    }
    func stop() {
        running = false
        timer?.invalidate()
    }
}
