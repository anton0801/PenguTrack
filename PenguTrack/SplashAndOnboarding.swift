import SwiftUI

//struct SplashView: View {
//    @State private var ringScale: CGFloat = 0.6
//    @State private var ringOpacity: Double = 0
//    @State private var titleOffset: CGFloat = 20
//    @State private var titleOpacity: Double = 0
//    @State private var penguinAppear: Bool = false
//    @State private var sparkleAngle: Double = 0
//
//    var body: some View {
//        ZStack {
//            LinearGradient(colors: [IcyPalette.icy, IcyPalette.blue],
//                           startPoint: .top, endPoint: .bottom)
//                .ignoresSafeArea()
//
//            // Concentric expanding rings
//            ForEach(0..<3, id: \.self) { i in
//                Circle()
//                    .stroke(IcyPalette.pure.opacity(0.5), lineWidth: 1.5)
//                    .frame(width: 220 + CGFloat(i) * 80, height: 220 + CGFloat(i) * 80)
//                    .scaleEffect(ringScale)
//                    .opacity(ringOpacity)
//                    .animation(
//                        .easeOut(duration: 1.6).delay(Double(i) * 0.18),
//                        value: ringScale
//                    )
//            }
//
//            // Sparkles
//            ZStack {
//                ForEach(0..<6, id: \.self) { i in
//                    Image(systemName: "snowflake")
//                        .foregroundColor(IcyPalette.pure)
//                        .font(.system(size: 14, weight: .bold))
//                        .offset(y: -150)
//                        .rotationEffect(.degrees(Double(i) * 60 + sparkleAngle))
//                }
//            }
//            .opacity(penguinAppear ? 1 : 0)
//
//            VStack(spacing: 22) {
//                PenguinView(mood: .happy, stage: .junior, size: 180)
//                    .scaleEffect(penguinAppear ? 1 : 0.5)
//                    .opacity(penguinAppear ? 1 : 0)
//                    .animation(.spring(response: 0.7, dampingFraction: 0.65), value: penguinAppear)
//
//                VStack(spacing: 8) {
//                    Text("Pengu Track")
//                        .font(IcyFont.display(34, weight: .bold))
//                        .foregroundColor(IcyPalette.text)
//                    Text("Care for your penguin. Care for yourself.")
//                        .font(IcyFont.body(14, weight: .medium))
//                        .foregroundColor(IcyPalette.muted)
//                }
//                .offset(y: titleOffset)
//                .opacity(titleOpacity)
//            }
//        }
//        .onAppear {
//            withAnimation(.easeOut(duration: 1.4)) {
//                ringScale = 1.4
//                ringOpacity = 0.0
//            }
//            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
//                penguinAppear = true
//            }
//            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
//                withAnimation(.easeOut(duration: 0.6)) {
//                    titleOffset = 0
//                    titleOpacity = 1
//                }
//            }
//            withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
//                sparkleAngle = 360
//            }
//        }
//    }
//}

struct OnboardingPage: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let mood: PenguinMood
    let stage: PenguinStage
    let scene: EnvironmentScene
}

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState

    @State private var currentIndex: Int = 0
    @State private var dragOffset: CGFloat = 0
    @State private var penguinTilt: Double = 0

    private let pages: [OnboardingPage] = [
        .init(title: "Take care of your little penguin",
              subtitle: "Your daily habits keep him alive. Build them gently, one at a time.",
              mood: .cold, stage: .chick, scene: .ice),
        .init(title: "Your habits keep him warm",
              subtitle: "Each task you complete adds warmth to his world.",
              mood: .normal, stage: .junior, scene: .snow),
        .init(title: "Grow together every day",
              subtitle: "Stay consistent and your penguin will evolve into something incredible.",
              mood: .happy, stage: .adult, scene: .aurora)
    ]

    var body: some View {
        ZStack {
            IcyPalette.bgGradient(for: pages[currentIndex].scene).ignoresSafeArea()
                .animation(.easeInOut(duration: 0.6), value: currentIndex)
            SnowfallView().opacity(0.5).allowsHitTesting(false)

            VStack {
                HStack {
                    Spacer()
                    Button("Skip") {
                        completeOnboarding()
                    }
                    .buttonStyle(IcyGhostButtonStyle())
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                ZStack {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { idx, page in
                        OnboardingPageView(page: page, tilt: penguinTilt)
                            .opacity(idx == currentIndex ? 1 : 0)
                            .offset(x: idx == currentIndex ? dragOffset : (idx < currentIndex ? -40 : 40))
                            .scaleEffect(idx == currentIndex ? 1 : 0.96)
                    }
                }
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            dragOffset = value.translation.width
                            penguinTilt = Double(value.translation.width / 18)
                        }
                        .onEnded { value in
                            let threshold: CGFloat = 60
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                                if value.translation.width < -threshold, currentIndex < pages.count - 1 {
                                    currentIndex += 1
                                } else if value.translation.width > threshold, currentIndex > 0 {
                                    currentIndex -= 1
                                }
                                dragOffset = 0
                                penguinTilt = 0
                            }
                        }
                )

                Spacer()

                // Page indicators
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        Capsule()
                            .fill(i == currentIndex ? IcyPalette.deepAccent : IcyPalette.pure.opacity(0.7))
                            .frame(width: i == currentIndex ? 28 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentIndex)
                    }
                }
                .padding(.bottom, 16)

                HStack(spacing: 12) {
                    if currentIndex > 0 {
                        Button("Back") {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                                currentIndex -= 1
                            }
                        }
                        .buttonStyle(IcySecondaryButtonStyle())
                        .frame(maxWidth: 120)
                    }

                    Button(currentIndex == pages.count - 1 ? "Get Started" : "Next") {
                        if currentIndex == pages.count - 1 {
                            completeOnboarding()
                        } else {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                                currentIndex += 1
                            }
                        }
                    }
                    .buttonStyle(IcyPrimaryButtonStyle())
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
        }
    }

    private func completeOnboarding() {
        withAnimation { appState.hasCompletedOnboarding = true }
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage
    let tilt: Double

    var body: some View {
        VStack(spacing: 28) {
            ZStack {
                Circle()
                    .fill(IcyPalette.pure.opacity(0.6))
                    .frame(width: 280, height: 280)
                    .blur(radius: 30)
                PenguinView(mood: page.mood, stage: page.stage, size: 220)
                    .rotationEffect(.degrees(tilt))
            }

            VStack(spacing: 12) {
                Text(page.title)
                    .font(IcyFont.display(28, weight: .bold))
                    .foregroundColor(IcyPalette.text)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                Text(page.subtitle)
                    .font(IcyFont.body(15))
                    .foregroundColor(IcyPalette.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
    }
}
