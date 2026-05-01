import SwiftUI

struct PenguinView: View {
    var mood: PenguinMood
    var stage: PenguinStage
    var size: CGFloat = 220
    /// Animate idle (waddle / blink)
    var animated: Bool = true

    @State private var bob: CGFloat = 0
    @State private var blink: Bool = false

    var bodyColor: Color {
        switch mood {
        case .cold:   return Color(hex: 0x1F3A5F)
        case .normal: return Color(hex: 0x172554)
        case .happy:  return Color(hex: 0x0F172A)
        }
    }
    var bellyColor: Color {
        switch mood {
        case .cold:   return Color(hex: 0xDBEAFE)
        case .normal: return Color(hex: 0xF1F5F9)
        case .happy:  return Color(hex: 0xFFFFFF)
        }
    }
    var beakColor: Color { Color(hex: 0xF59E0B) }
    var blushColor: Color { mood == .happy ? Color(hex: 0xFCA5A5).opacity(0.9) : .clear }

    var stageScale: CGFloat {
        switch stage {
        case .egg: return 0.85
        case .chick: return 0.95
        case .junior: return 1.0
        case .adult: return 1.08
        case .explorer: return 1.12
        }
    }

    var body: some View {
        ZStack {
            // Soft glow halo when happy
            if mood == .happy {
                Circle()
                    .fill(RadialGradient(colors: [Color.yellow.opacity(0.35), .clear],
                                         center: .center, startRadius: 0, endRadius: size * 0.55))
                    .frame(width: size * 1.2, height: size * 1.2)
            }

            // Cold breath cloud
            if mood == .cold {
                Circle()
                    .fill(IcyPalette.pure.opacity(0.5))
                    .frame(width: size * 0.18, height: size * 0.12)
                    .offset(x: size * 0.32, y: -size * 0.08)
                    .blur(radius: 4)
            }

            ZStack {
                // Egg stage = show egg only
                if stage == .egg {
                    EggShape()
                        .fill(LinearGradient(colors: [Color(hex: 0xFFFAF0), Color(hex: 0xFEF3C7)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: size * 0.55, height: size * 0.7)
                        .overlay(
                            EggShape()
                                .stroke(Color(hex: 0xE5D9B6), lineWidth: 2)
                        )
                        .overlay(
                            // Cracks
                            Path { p in
                                p.move(to: CGPoint(x: size * 0.27, y: size * 0.3))
                                p.addLine(to: CGPoint(x: size * 0.32, y: size * 0.34))
                                p.addLine(to: CGPoint(x: size * 0.28, y: size * 0.38))
                                p.addLine(to: CGPoint(x: size * 0.34, y: size * 0.42))
                            }
                            .stroke(Color(hex: 0xCBB67A), lineWidth: 1.4)
                        )
                } else {
                    penguinBody
                }
            }
            .scaleEffect(stageScale)
            .offset(y: animated ? bob : 0)
        }
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                bob = -6
            }
            startBlinking()
        }
    }

    private var penguinBody: some View {
        ZStack {
            // Feet
            HStack(spacing: size * 0.05) {
                Capsule().fill(beakColor)
                    .frame(width: size * 0.12, height: size * 0.06)
                Capsule().fill(beakColor)
                    .frame(width: size * 0.12, height: size * 0.06)
            }
            .offset(y: size * 0.42)

            // Body (pear shape)
            PenguinBodyShape()
                .fill(bodyColor)
                .frame(width: size * 0.7, height: size * 0.9)

            // Belly
            PenguinBellyShape()
                .fill(bellyColor)
                .frame(width: size * 0.46, height: size * 0.6)
                .offset(y: size * 0.06)

            // Wings
            PenguinWingShape()
                .fill(bodyColor)
                .frame(width: size * 0.18, height: size * 0.4)
                .offset(x: -size * 0.32, y: size * 0.05)
                .rotationEffect(.degrees(mood == .happy ? -18 : -8))
            PenguinWingShape()
                .fill(bodyColor)
                .frame(width: size * 0.18, height: size * 0.4)
                .scaleEffect(x: -1, y: 1)
                .offset(x: size * 0.32, y: size * 0.05)
                .rotationEffect(.degrees(mood == .happy ? 18 : 8))

            // Eyes
            HStack(spacing: size * 0.07) {
                Eye(blink: blink, scale: size / 220)
                Eye(blink: blink, scale: size / 220)
            }
            .offset(y: -size * 0.18)

            // Beak (triangle)
            Triangle()
                .fill(beakColor)
                .frame(width: size * 0.1, height: size * 0.07)
                .offset(y: -size * 0.1)

            // Blush
            HStack(spacing: size * 0.18) {
                Circle().fill(blushColor).frame(width: size * 0.06, height: size * 0.06).blur(radius: 1)
                Circle().fill(blushColor).frame(width: size * 0.06, height: size * 0.06).blur(radius: 1)
            }
            .offset(y: -size * 0.1)

            // Stage extras
            if stage == .junior || stage == .adult || stage == .explorer {
                // Scarf
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xEF4444), Color(hex: 0xF59E0B)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: size * 0.5, height: size * 0.08)
                    .offset(y: -size * 0.02)
            }
            if stage == .adult || stage == .explorer {
                // Earmuffs band
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(hex: 0xE0F2FE))
                    .frame(width: size * 0.36, height: size * 0.04)
                    .offset(y: -size * 0.31)
                Circle().fill(Color(hex: 0x60A5FA))
                    .frame(width: size * 0.09, height: size * 0.09)
                    .offset(x: -size * 0.18, y: -size * 0.27)
                Circle().fill(Color(hex: 0x60A5FA))
                    .frame(width: size * 0.09, height: size * 0.09)
                    .offset(x: size * 0.18, y: -size * 0.27)
            }
            if stage == .explorer {
                // Tiny crown
                CrownShape()
                    .fill(Color(hex: 0xFBBF24))
                    .frame(width: size * 0.28, height: size * 0.12)
                    .offset(y: -size * 0.42)
            }
        }
        .frame(width: size, height: size)
    }

    private func startBlinking() {
        DispatchQueue.main.asyncAfter(deadline: .now() + Double.random(in: 2.0...4.0)) {
            withAnimation(.easeInOut(duration: 0.12)) { blink = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                withAnimation(.easeInOut(duration: 0.12)) { blink = false }
                startBlinking()
            }
        }
    }
}

// MARK: - Eye

private struct Eye: View {
    var blink: Bool
    var scale: CGFloat
    var body: some View {
        ZStack {
            Capsule()
                .fill(Color.white)
                .frame(width: 18 * scale, height: blink ? 2 : 22 * scale)
                .overlay(
                    Capsule().stroke(Color(hex: 0x0F172A).opacity(0.15), lineWidth: 0.5)
                )
            Circle()
                .fill(Color(hex: 0x0F172A))
                .frame(width: 8 * scale, height: blink ? 0 : 10 * scale)
                .offset(x: 1)
        }
    }
}

// MARK: - Shapes

struct PenguinBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.55),
                   control1: CGPoint(x: w * 0.05, y: h * 0.05),
                   control2: CGPoint(x: -w * 0.05, y: h * 0.35))
        p.addCurve(to: CGPoint(x: w * 0.5, y: h),
                   control1: CGPoint(x: 0, y: h * 0.95),
                   control2: CGPoint(x: w * 0.2, y: h))
        p.addCurve(to: CGPoint(x: w, y: h * 0.55),
                   control1: CGPoint(x: w * 0.8, y: h),
                   control2: CGPoint(x: w, y: h * 0.95))
        p.addCurve(to: CGPoint(x: w * 0.5, y: 0),
                   control1: CGPoint(x: w * 1.05, y: h * 0.35),
                   control2: CGPoint(x: w * 0.95, y: h * 0.05))
        return p
    }
}

struct PenguTrackConsentView: View {
    
    let viewModel: PenguTrackViewModel
    
    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT\nBONUSES AND PROMOS")
            .font(.system(size: 24, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.grantConsent()
            } label: {
                Image("pengu_track_screen_btn")
                    .resizable()
                    .frame(width: 300, height: 55)
            }
            
            Button {
                viewModel.skipConsent()
            } label: {
                Text("Skip")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, 12)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image(geometry.size.width > geometry.size.height ? "pengu_track2" : "pengu_track1")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea().opacity(0.9)
                
                if geometry.size.width < geometry.size.height {
                    VStack(spacing: 12) {
                        Spacer()
                        titleText
                            .multilineTextAlignment(.center)
                        subtitleText
                            .multilineTextAlignment(.center)
                        actionButtons
                    }
                    .padding(.bottom, 24)
                } else {
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 12) {
                            Spacer()
                            titleText
                            subtitleText
                        }
                        Spacer()
                        VStack {
                            Spacer()
                            actionButtons
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM\nOUR CASINO")
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }
}

struct PenguinBellyShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.55),
                   control1: CGPoint(x: w * 0.1, y: h * 0.05),
                   control2: CGPoint(x: 0, y: h * 0.3))
        p.addCurve(to: CGPoint(x: w * 0.5, y: h),
                   control1: CGPoint(x: 0, y: h * 0.85),
                   control2: CGPoint(x: w * 0.2, y: h))
        p.addCurve(to: CGPoint(x: w, y: h * 0.55),
                   control1: CGPoint(x: w * 0.8, y: h),
                   control2: CGPoint(x: w, y: h * 0.85))
        p.addCurve(to: CGPoint(x: w * 0.5, y: 0),
                   control1: CGPoint(x: w, y: h * 0.3),
                   control2: CGPoint(x: w * 0.9, y: h * 0.05))
        return p
    }
}

struct PenguinWingShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w * 0.6, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.6),
                   control1: CGPoint(x: w * 0.1, y: h * 0.1),
                   control2: CGPoint(x: -w * 0.1, y: h * 0.4))
        p.addCurve(to: CGPoint(x: w * 0.6, y: h),
                   control1: CGPoint(x: w * 0.1, y: h * 0.95),
                   control2: CGPoint(x: w * 0.4, y: h))
        p.closeSubpath()
        return p
    }
}

struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w * 0.5, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.65),
                   control1: CGPoint(x: w * 0.05, y: h * 0.1),
                   control2: CGPoint(x: 0, y: h * 0.45))
        p.addCurve(to: CGPoint(x: w * 0.5, y: h),
                   control1: CGPoint(x: 0, y: h),
                   control2: CGPoint(x: w * 0.2, y: h))
        p.addCurve(to: CGPoint(x: w, y: h * 0.65),
                   control1: CGPoint(x: w * 0.8, y: h),
                   control2: CGPoint(x: w, y: h))
        p.addCurve(to: CGPoint(x: w * 0.5, y: 0),
                   control1: CGPoint(x: w, y: h * 0.45),
                   control2: CGPoint(x: w * 0.95, y: h * 0.1))
        return p
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

struct CrownShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.4))
        p.addLine(to: CGPoint(x: w * 0.2, y: h * 0.6))
        p.addLine(to: CGPoint(x: w * 0.4, y: 0))
        p.addLine(to: CGPoint(x: w * 0.5, y: h * 0.6))
        p.addLine(to: CGPoint(x: w * 0.6, y: 0))
        p.addLine(to: CGPoint(x: w * 0.8, y: h * 0.6))
        p.addLine(to: CGPoint(x: w, y: h * 0.4))
        p.addLine(to: CGPoint(x: w, y: h))
        p.closeSubpath()
        return p
    }
}
