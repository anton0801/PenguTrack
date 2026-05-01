import SwiftUI
import Combine
import Network

struct SplashView: View {
    
    // Этапы. Скорость подобрана так, чтобы общий таймлайн ~ 2.6–2.8s.
    private enum Phase: Int { case idle, crystal, reveal, hatch, alive, exit }
    @State private var phase: Phase = .idle
    
    // Активный флаг. Гасим всё в onDisappear.
    @State private var isAlive: Bool = false
    
    // Бесконечные циклы (запускаются в фазе .alive, останавливаются в exit/onDisappear)
    @State private var breathing = false
    @State private var blink = false
    @State private var floatY: CGFloat = 0
    @State private var auraPulse = false
    @State private var shardsRotation: Double = 0
    @State private var driftPhase: CGFloat = 0
    
    // Триггеры одноразовых анимаций
    @State private var crystalScale: CGFloat = 0.2
    @State private var crystalRotation: Double = -90
    @State private var crystalOpacity: Double = 0
    @State private var revealMask: CGFloat = 0   // 0..1, размер «дырки» в снежинке
    @State private var eggCrack: CGFloat = 0     // 0..1
    @State private var eggOpacity: Double = 0
    @State private var penguinScale: CGFloat = 0.001
    @State private var penguinOpacity: Double = 0
    @StateObject private var viewModel = PenguTrackViewModel()
    @State private var networkMonitor = NWPathMonitor()
    @State private var cancellables = Set<AnyCancellable>()
    @State private var titleOpacity: Double = 0
    @State private var rootOpacity: Double = 1
    
    // Таски, чтобы корректно отменить при exit
    @State private var driftTask: Task<Void, Never>? = nil
    @State private var schedulingTask: Task<Void, Never>? = nil
    
    var body: some View {
        NavigationView {
            GeometryReader { geo in
                ZStack {
                    // 1. Многослойный icy фон с глубиной
                    background(size: geo.size)
                    
                    // 2. Парящие parallax-снежинки на двух слоях
                    if isAlive {
                        BackdropFlakes(driftPhase: driftPhase, layer: .far,  size: geo.size)
                        BackdropFlakes(driftPhase: driftPhase, layer: .near, size: geo.size)
                    }
                    
                    // 3. Орбитальные осколки льда вокруг героя (живая «загрузка»)
                    if phase.rawValue >= Phase.alive.rawValue {
                        OrbitShards(rotation: shardsRotation)
                            .frame(width: 260, height: 260)
                            .blur(radius: 0.4)
                            .opacity(0.85)
                    }
                    
                    NavigationLink(
                        destination: PenguTrackWebView().navigationBarHidden(true),
                        isActive: $viewModel.navigateToWeb
                    ) { EmptyView() }
                    
                    NavigationLink(
                        destination: RootView().navigationBarBackButtonHidden(true),
                        isActive: $viewModel.navigateToMain
                    ) { EmptyView() }
                    
                    // 4. Кристалл снежинки → раскрытие → яйцо → пингвин
                    ZStack {
                        // Тёплый ореол вокруг героя
                        if phase.rawValue >= Phase.hatch.rawValue {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.55),
                                            Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.0)
                                        ],
                                        center: .center, startRadius: 6, endRadius: 160
                                    )
                                )
                                .frame(width: 280, height: 280)
                                .scaleEffect(auraPulse ? 1.06 : 0.92)
                                .opacity(auraPulse ? 0.95 : 0.65)
                                .blur(radius: 6)
                        }
                        
                        // Снежинка-кристалл
                        SnowflakeCrystal(revealMask: revealMask)
                            .frame(width: 220, height: 220)
                            .scaleEffect(crystalScale)
                            .rotationEffect(.degrees(crystalRotation))
                            .opacity(crystalOpacity)
                            .blur(radius: phase == .alive ? 8 : 0)
                            .opacity(phase == .alive ? 0.0 : crystalOpacity)
                            .animation(.easeOut(duration: 0.6), value: phase)
                        
                        // Яйцо (появляется из глубины)
                        EggView(crack: eggCrack)
                            .frame(width: 120, height: 150)
                            .scaleEffect(phase == .hatch ? 1.04 : 1.0)
                            .opacity(eggOpacity)
                            .blur(radius: phase == .alive ? 12 : 0)
                            .opacity(phase == .alive ? 0 : eggOpacity)
                        
                        // Пингвин — живой герой
                        HappyHatchling(blink: blink, breathing: breathing)
                            .frame(width: 140, height: 160)
                            .scaleEffect(penguinScale)
                            .opacity(penguinOpacity)
                            .offset(y: floatY)
                    }
                    
                    // 5. Тайтл внизу
                    VStack {
                        Spacer()
                        titleBlock
                            .opacity(titleOpacity)
                            .padding(.bottom, 64)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea()
            .opacity(rootOpacity)
            .onDisappear { teardown() }
            .fullScreenCover(isPresented: $viewModel.showPermissionPrompt) {
                PenguTrackConsentView(viewModel: viewModel)
            }
            .fullScreenCover(isPresented: $viewModel.showOfflineView) {
                OfflineView()
            }
            .onAppear {
                setupStreams()
                start()
                setupNetworkMonitoring()
                viewModel.boot()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Background
    
    @ViewBuilder
    private func background(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.88, green: 0.95, blue: 1.0),
                    Color(red: 0.73, green: 0.90, blue: 0.99),
                    Color(red: 0.85, green: 0.94, blue: 1.0)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            
            // Световое пятно сверху
            RadialGradient(
                colors: [Color.white.opacity(0.9), Color.white.opacity(0.0)],
                center: .init(x: 0.3, y: 0.15),
                startRadius: 10, endRadius: max(size.width, size.height) * 0.6
            )
            .blendMode(.plusLighter)
            
            // Холодный «ground glow»
            RadialGradient(
                colors: [
                    Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.35),
                    Color.clear
                ],
                center: .init(x: 0.5, y: 0.85),
                startRadius: 10, endRadius: max(size.width, size.height) * 0.7
            )
        }
    }
    
    
    private func setupStreams() {
        NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))
            .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestAttribution(data)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))
            .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestDeeplinks(data)
            }
            .store(in: &cancellables)
    }
    // MARK: - Title
    
    private var titleBlock: some View {
        VStack(spacing: 6) {
            Text("Pengu Track")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.06, green: 0.09, blue: 0.16))
                .shadow(color: Color.white.opacity(0.6), radius: 6, x: 0, y: 1)
            Text("Warm habits, happy penguin")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(Color(red: 0.39, green: 0.45, blue: 0.55))
        }
    }
    
    // MARK: - Choreography
    
    private func start() {
        guard !isAlive else { return }
        isAlive = true
        
        // Бесконечный «дрейф» снежинок (parallax)
        driftTask = Task { @MainActor in
            while !Task.isCancelled {
                withAnimation(.linear(duration: 0.016)) { driftPhase += 0.0025 }
                try? await Task.sleep(nanoseconds: 16_000_000) // ~60fps
            }
        }
        
        // Сценарий
        schedulingTask = Task { @MainActor in
            // 0 → crystal
            phase = .crystal
            withAnimation(.spring(response: 0.9, dampingFraction: 0.62)) {
                crystalScale = 1.0
                crystalRotation = 0
                crystalOpacity = 1
            }
            try? await Task.sleep(nanoseconds: 700_000_000)
            if Task.isCancelled { return }
            
            // crystal → reveal (раскрытие — отверстие в центре снежинки растёт,
            // и сквозь него с глубины проявляется яйцо)
            phase = .reveal
            withAnimation(.easeInOut(duration: 0.7)) {
                revealMask = 1.0
                eggOpacity = 1
            }
            try? await Task.sleep(nanoseconds: 700_000_000)
            if Task.isCancelled { return }
            
            // reveal → hatch (трещина и вылупление)
            phase = .hatch
            withAnimation(.easeInOut(duration: 0.5)) { eggCrack = 1.0 }
            try? await Task.sleep(nanoseconds: 380_000_000)
            if Task.isCancelled { return }
            
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) {
                penguinScale = 1.0
                penguinOpacity = 1
            }
            try? await Task.sleep(nanoseconds: 320_000_000)
            if Task.isCancelled { return }
            
            // hatch → alive (бесконечная «загрузка» через жизнь пингвина)
            phase = .alive
            
            withAnimation(.easeOut(duration: 0.5)) { titleOpacity = 1 }
            
            // Бесконечные циклы: дыхание, парение, аура, орбитальные осколки
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                breathing = true
            }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                floatY = -6
            }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                auraPulse = true
            }
            withAnimation(.linear(duration: 9).repeatForever(autoreverses: false)) {
                shardsRotation = 360
            }
            
            // Цикл моргания
            while !Task.isCancelled && phase == .alive {
                try? await Task.sleep(nanoseconds: UInt64.random(in: 2_400_000_000 ... 3_400_000_000))
                if Task.isCancelled || phase != .alive { break }
                withAnimation(.easeInOut(duration: 0.09)) { blink = true }
                try? await Task.sleep(nanoseconds: 130_000_000)
                withAnimation(.easeInOut(duration: 0.09)) { blink = false }
            }
        }
    }
    
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            Task { @MainActor in
                viewModel.networkConnectivityChanged(path.status == .satisfied)
            }
        }
        networkMonitor.start(queue: .global(qos: .background))
    }
    
    private func teardown() {
        isAlive = false
        // Останавливаем повторяющиеся анимации, выставляя финальные значения без repeatForever
        withAnimation(.linear(duration: 0)) {
            breathing = false
            floatY = 0
            auraPulse = false
        }
        // Отменяем фоновые таски — память чистая
        driftTask?.cancel()
        schedulingTask?.cancel()
        driftTask = nil
        schedulingTask = nil
    }
}

// MARK: - Snowflake crystal (с раскрывающейся «дыркой» в центре)

private struct SnowflakeCrystal: View {
    var revealMask: CGFloat   // 0...1

    var body: some View {
        ZStack {
            // Холодный ободок
            Circle()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.9),
                            Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.6),
                            Color.white.opacity(0.0)
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
                .scaleEffect(0.92)
                .blur(radius: 0.6)

            // 6-лучевая снежинка
            ZStack {
                ForEach(0..<6, id: \.self) { i in
                    SnowflakeArm()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.95),
                                    Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.85)
                                ],
                                startPoint: .top, endPoint: .bottom
                            ),
                            style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
                        )
                        .rotationEffect(.degrees(Double(i) * 60))
                        .shadow(color: Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.55),
                                radius: 4, x: 0, y: 0)
                }
            }
            .compositingGroup()
            // Маска, которая «вырезает» центр кристалла по мере reveal:
            // снежинка остаётся, а в её ядре открывается окно к слою глубже.
            .mask(
                Rectangle()
                    .overlay(
                        Circle()
                            .frame(width: 220 * revealMask, height: 220 * revealMask)
                            .blendMode(.destinationOut)
                    )
                    .compositingGroup()
            )

            // Лёгкий внутренний glow в момент раскрытия
            Circle()
                .fill(Color.white.opacity(0.55))
                .frame(width: 220 * revealMask, height: 220 * revealMask)
                .blur(radius: 14)
                .opacity(Double(revealMask) * 0.9)
        }
    }
}

private struct SnowflakeArm: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX
        let cy = rect.midY
        let len = rect.height * 0.46
        var p = Path()
        // Главный луч
        p.move(to: CGPoint(x: cx, y: cy))
        p.addLine(to: CGPoint(x: cx, y: cy - len))

        // Ветви
        let branch1 = cy - len * 0.55
        let branch2 = cy - len * 0.78
        let bw1 = len * 0.22
        let bw2 = len * 0.14
        p.move(to: CGPoint(x: cx, y: branch1))
        p.addLine(to: CGPoint(x: cx - bw1, y: branch1 - bw1))
        p.move(to: CGPoint(x: cx, y: branch1))
        p.addLine(to: CGPoint(x: cx + bw1, y: branch1 - bw1))

        p.move(to: CGPoint(x: cx, y: branch2))
        p.addLine(to: CGPoint(x: cx - bw2, y: branch2 - bw2))
        p.move(to: CGPoint(x: cx, y: branch2))
        p.addLine(to: CGPoint(x: cx + bw2, y: branch2 - bw2))

        return p
    }
}

// MARK: - Egg with crack

private struct EggView: View {
    var crack: CGFloat   // 0...1

    var body: some View {
        ZStack {
            // Тень
            Ellipse()
                .fill(Color.black.opacity(0.10))
                .frame(width: 90, height: 14)
                .blur(radius: 4)
                .offset(y: 70)

            // Яйцо
            EggShapeSplash()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.97, green: 0.98, blue: 1.0),
                            Color(red: 0.85, green: 0.92, blue: 0.99)
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    EggShapeSplash()
                        .stroke(Color.white.opacity(0.7), lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(0.10), radius: 8, x: 0, y: 4)

            // Глянец
            EggShapeSplash()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.55), Color.clear],
                        startPoint: .topLeading, endPoint: .center
                    )
                )
                .scaleEffect(0.85, anchor: .topLeading)
                .blur(radius: 2)

            // Трещина
            CrackPath(progress: crack)
                .stroke(Color(red: 0.06, green: 0.09, blue: 0.16).opacity(0.7),
                        style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
                .shadow(color: Color.white.opacity(0.6), radius: 0.5, x: 0, y: 0.5)
        }
    }
}

private struct EggShapeSplash: Shape {
    func path(in rect: CGRect) -> Path {
        // Слегка вытянутая капля
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.midY + h * 0.05),
                   control1: CGPoint(x: rect.maxX, y: rect.minY + h * 0.18),
                   control2: CGPoint(x: rect.maxX, y: rect.midY - h * 0.05))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.maxX, y: rect.maxY - h * 0.05),
                   control2: CGPoint(x: rect.midX + w * 0.28, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.minX, y: rect.midY + h * 0.05),
                   control1: CGPoint(x: rect.midX - w * 0.28, y: rect.maxY),
                   control2: CGPoint(x: rect.minX, y: rect.maxY - h * 0.05))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.minX, y: rect.midY - h * 0.05),
                   control2: CGPoint(x: rect.minX, y: rect.minY + h * 0.18))
        p.closeSubpath()
        return p
    }
}

private struct CrackPath: Shape {
    var progress: CGFloat
    var animatableData: CGFloat {
        get { progress } set { progress = newValue }
    }
    func path(in rect: CGRect) -> Path {
        // Зигзаг от верхушки к середине
        let pts = [
            CGPoint(x: rect.midX,            y: rect.minY + rect.height * 0.18),
            CGPoint(x: rect.midX - 8,        y: rect.minY + rect.height * 0.30),
            CGPoint(x: rect.midX + 6,        y: rect.minY + rect.height * 0.42),
            CGPoint(x: rect.midX - 10,       y: rect.minY + rect.height * 0.55),
            CGPoint(x: rect.midX + 4,        y: rect.minY + rect.height * 0.68)
        ]
        var p = Path()
        guard progress > 0, pts.count > 1 else { return p }
        p.move(to: pts[0])
        let total = CGFloat(pts.count - 1)
        let visible = max(0, min(total, total * progress))
        let fullSegs = Int(floor(visible))
 
        if fullSegs >= 1 {
            for i in 1...min(fullSegs, pts.count - 1) {
                p.addLine(to: pts[i])
            }
        }
        if fullSegs < pts.count - 1 {
            let frac = visible - CGFloat(fullSegs)
            let a = pts[fullSegs]
            let b = pts[fullSegs + 1]
            let interp = CGPoint(x: a.x + (b.x - a.x) * frac,
                                 y: a.y + (b.y - a.y) * frac)
            p.addLine(to: interp)
        }
        return p
    }
}

// MARK: - Hatchling penguin (счастливый, моргающий, дышащий)

private struct HappyHatchling: View {
    var blink: Bool
    var breathing: Bool

    private let bodyTop = Color(red: 0.12, green: 0.16, blue: 0.24)
    private let bodyBottom = Color(red: 0.06, green: 0.09, blue: 0.16)
    private let belly = Color.white
    private let beak = Color(red: 0.97, green: 0.62, blue: 0.20)
    private let blush = Color(red: 0.99, green: 0.71, blue: 0.78)

    var body: some View {
        ZStack {
            // Тень
            Ellipse()
                .fill(Color.black.opacity(0.14))
                .frame(width: 90, height: 12)
                .blur(radius: 4)
                .offset(y: 76)

            // Тело
            BodyShape()
                .fill(LinearGradient(colors: [bodyTop, bodyBottom],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 120, height: 140)
                .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 6)
                .scaleEffect(x: 1.0, y: breathing ? 1.025 : 0.995, anchor: .bottom)

            // Живот
            BellyShape()
                .fill(belly)
                .frame(width: 78, height: 100)
                .offset(y: 14)

            // Левое крыло
            WingShape()
                .fill(LinearGradient(colors: [bodyTop, bodyBottom],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 26, height: 60)
                .offset(x: -50, y: 8)
                .rotationEffect(.degrees(breathing ? -8 : -4), anchor: .top)

            // Правое крыло
            WingShape()
                .fill(LinearGradient(colors: [bodyTop, bodyBottom],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 26, height: 60)
                .scaleEffect(x: -1, y: 1)
                .offset(x: 50, y: 8)
                .rotationEffect(.degrees(breathing ? 8 : 4), anchor: .top)

            // Глаза
            HStack(spacing: 18) {
                eye
                eye
            }
            .offset(y: -22)

            // Румянец
            HStack(spacing: 36) {
                Circle().fill(blush.opacity(0.7)).frame(width: 10, height: 7).blur(radius: 1)
                Circle().fill(blush.opacity(0.7)).frame(width: 10, height: 7).blur(radius: 1)
            }
            .offset(y: -10)

            // Клюв (улыбка)
            BeakShape()
                .fill(beak)
                .frame(width: 16, height: 10)
                .offset(y: -6)

            // Скорлупа сверху как «кепка»
            EggCapShape()
                .fill(Color.white.opacity(0.92))
                .frame(width: 70, height: 28)
                .overlay(
                    EggCapShape()
                        .stroke(Color(red: 0.85, green: 0.92, blue: 0.99), lineWidth: 1)
                )
                .offset(y: -58)
                .rotationEffect(.degrees(-8))
        }
    }

    private var eye: some View {
        ZStack {
            Capsule()
                .fill(Color(red: 0.06, green: 0.09, blue: 0.16))
                .frame(width: 9, height: blink ? 1.6 : 11)
                .animation(.easeInOut(duration: 0.09), value: blink)
            // Блик
            if !blink {
                Circle()
                    .fill(Color.white)
                    .frame(width: 2.6, height: 2.6)
                    .offset(x: 1.6, y: -2.0)
            }
        }
    }
}

// Тело пингвина — мягкая капля
private struct BodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.midX, y: rect.minY + h * 0.02))
        p.addCurve(to: CGPoint(x: rect.maxX - 2, y: rect.midY + h * 0.18),
                   control1: CGPoint(x: rect.maxX, y: rect.minY + h * 0.18),
                   control2: CGPoint(x: rect.maxX, y: rect.midY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.maxX - 4, y: rect.maxY - h * 0.04),
                   control2: CGPoint(x: rect.midX + w * 0.30, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.minX + 2, y: rect.midY + h * 0.18),
                   control1: CGPoint(x: rect.midX - w * 0.30, y: rect.maxY),
                   control2: CGPoint(x: rect.minX + 4, y: rect.maxY - h * 0.04))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY + h * 0.02),
                   control1: CGPoint(x: rect.minX, y: rect.midY),
                   control2: CGPoint(x: rect.minX, y: rect.minY + h * 0.18))
        p.closeSubpath()
        return p
    }
}

private struct BellyShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.midY + h * 0.08),
                   control1: CGPoint(x: rect.maxX, y: rect.minY + h * 0.18),
                   control2: CGPoint(x: rect.maxX, y: rect.midY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.maxX, y: rect.maxY - h * 0.04),
                   control2: CGPoint(x: rect.midX + w * 0.32, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.minX, y: rect.midY + h * 0.08),
                   control1: CGPoint(x: rect.midX - w * 0.32, y: rect.maxY),
                   control2: CGPoint(x: rect.minX, y: rect.maxY - h * 0.04))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.minX, y: rect.midY),
                   control2: CGPoint(x: rect.minX, y: rect.minY + h * 0.18))
        p.closeSubpath()
        return p
    }
}

private struct WingShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                       control: CGPoint(x: rect.maxX + 4, y: rect.midY))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                       control: CGPoint(x: rect.minX - 2, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

private struct BeakShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        // Маленький треугольник с округлой нижней точкой
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.midY),
                       control: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct EggCapShape: Shape {
    // «Зигзагнутая» нижняя кромка скорлупы
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY * 0.6))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY * 0.6),
                       control: CGPoint(x: rect.midX, y: rect.minY - h * 0.15))
        // зигзаг вниз
        let teeth: CGFloat = 6
        let stepX = w / teeth
        var x = rect.maxX
        var down = true
        for _ in 0..<Int(teeth) {
            x -= stepX
            let y = down ? rect.maxY : rect.maxY * 0.7
            p.addLine(to: CGPoint(x: x, y: y))
            down.toggle()
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Orbit shards (живая «загрузка» — кристаллы льда вращаются вокруг героя)

private struct OrbitShards: View {
    var rotation: Double

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                IceShard()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.95),
                                Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.55)
                            ],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .frame(width: 8 + CGFloat(i % 3) * 2,
                           height: 14 + CGFloat(i % 4) * 3)
                    .shadow(color: Color(red: 0.49, green: 0.83, blue: 0.99).opacity(0.6),
                            radius: 4, x: 0, y: 0)
                    .offset(y: -110)
                    .rotationEffect(.degrees(Double(i) * (360.0 / 8.0)))
                    .opacity(i.isMultiple(of: 2) ? 0.95 : 0.7)
            }
        }
        .rotationEffect(.degrees(rotation))
    }
}

private struct IceShard: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Backdrop drifting flakes (parallax)

private struct BackdropFlakes: View {
    enum Layer { case far, near }
    var driftPhase: CGFloat
    var layer: Layer
    var size: CGSize

    private var seeds: [Flake] {
        // Детерминированные «случайные» снежинки — без перерасчёта на каждый рендер
        let count = layer == .far ? 22 : 12
        let salt: UInt64 = layer == .far ? 7 : 31
        var rng = SeededRNG(seed: salt)
        return (0..<count).map { i in
            Flake(
                x: CGFloat(rng.nextDouble()),
                y: CGFloat(rng.nextDouble()),
                size: CGFloat(rng.nextDouble()) * (layer == .far ? 4 : 8) + (layer == .far ? 2 : 4),
                speed: CGFloat(rng.nextDouble()) * 0.6 + (layer == .far ? 0.3 : 0.7),
                phase: CGFloat(rng.nextDouble()) * 6.28,
                opacity: layer == .far ? 0.45 : 0.85,
                blur: layer == .far ? 1.4 : 0.0,
                index: i
            )
        }
    }

    var body: some View {
        ZStack {
            ForEach(seeds, id: \.index) { f in
                let baseY = (f.y * size.height + driftPhase * 220 * f.speed)
                    .truncatingRemainder(dividingBy: size.height + 20)
                let wobble = sin((driftPhase * 6) + f.phase) * (layer == .far ? 4 : 10)
                Image(systemName: "snowflake")
                    .font(.system(size: f.size, weight: .regular))
                    .foregroundColor(Color.white.opacity(f.opacity))
                    .blur(radius: f.blur)
                    .position(x: f.x * size.width + wobble, y: baseY)
            }
        }
        .allowsHitTesting(false)
    }

    private struct Flake {
        let x, y, size, speed, phase, opacity, blur: CGFloat
        let index: Int
    }
}

// Простой детерминированный RNG (xorshift) — стабильные позиции между кадрами
private struct SeededRNG {
    private var state: UInt64
    init(seed: UInt64) { self.state = seed == 0 ? 0xDEADBEEF : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
    mutating func nextDouble() -> Double {
        Double(next() % 100_000) / 100_000.0
    }
}

// MARK: - Preview

#if DEBUG
struct SplashView_Previews: PreviewProvider {
    static var previews: some View {
        SplashView()
            .environmentObject(AppState())
            .environmentObject(AuthViewModel())
            .environmentObject(HabitsViewModel())
            .environmentObject(PenguinViewModel())
            .environmentObject(NotificationsViewModel())
    }
}
#endif
