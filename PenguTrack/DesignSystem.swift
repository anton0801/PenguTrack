//
//  DesignSystem.swift
//  Pengu Track
//
//  Icy palette, typography, and reusable components.
//

import SwiftUI

// MARK: - Color Palette

enum IcyPalette {
    static let icy        = Color(hex: 0xE0F2FE)  // ледяной
    static let blue       = Color(hex: 0xBAE6FD)  // голубой
    static let accent     = Color(hex: 0x7DD3FC)  // акцент
    static let deepAccent = Color(hex: 0x38BDF8)  // глубокий акцент
    static let pure       = Color(hex: 0xFFFFFF)  // чистый
    static let text       = Color(hex: 0x0F172A)  // текст
    static let muted      = Color(hex: 0x64748B)  // вторичный
    static let textMuted  = Color(hex: 0x64748B)  // alias for muted
    static let line       = Color(hex: 0xCBD5E1)  // линии
    static let warmGlow   = Color(hex: 0xFEF3C7)  // тепло (для счастливого)
    static let cold       = Color(hex: 0x93C5FD)  // мороз
    static let coldBlue   = Color(hex: 0x93C5FD)  // alias for cold
    static let danger     = Color(hex: 0xF43F5E)  // ошибки
    static let success    = Color(hex: 0x22C55E)  // успех
    static let nightDeep  = Color(hex: 0x0B1220)  // ночной фон
    static let nightCard  = Color(hex: 0x1E293B)  // ночная карточка

    static func bgGradient(for env: EnvironmentScene) -> LinearGradient {
        switch env {
        case .ice:
            return LinearGradient(colors: [icy, blue], startPoint: .top, endPoint: .bottom)
        case .snow:
            return LinearGradient(colors: [pure, icy], startPoint: .top, endPoint: .bottom)
        case .night:
            return LinearGradient(colors: [Color(hex: 0x1E293B), Color(hex: 0x0F172A)], startPoint: .top, endPoint: .bottom)
        case .aurora:
            return LinearGradient(colors: [Color(hex: 0xBAE6FD), Color(hex: 0xC7D2FE), Color(hex: 0xFBCFE8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    /// String-based hex init: "F59E0B", "#F59E0B", "FFF" all valid.
    init(hex: String, alpha: Double = 1.0) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 {
            // expand "FFF" -> "FFFFFF"
            s = s.map { "\($0)\($0)" }.joined()
        }
        let scanner = Scanner(string: s)
        var v: UInt64 = 0
        scanner.scanHexInt64(&v)
        self.init(hex: UInt32(v & 0xFFFFFF), alpha: alpha)
    }
}

// MARK: - Typography

enum IcyFont {
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    // Convenience static tokens (different signatures than the funcs above
    // so there's no resolution conflict).
    static let title:    Font = .system(size: 26, weight: .bold,     design: .rounded)
    static let headline: Font = .system(size: 18, weight: .semibold, design: .rounded)
    static let bodyText: Font = .system(size: 15, weight: .regular,  design: .rounded)
    static let caption:  Font = .system(size: 12, weight: .regular,  design: .rounded)
}

// MARK: - Background Shell

struct IcyBackground: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var penguinVM: PenguinViewModel

    var body: some View {
        ZStack {
            IcyPalette.bgGradient(for: appState.environmentScene).ignoresSafeArea()
            // Subtle snow particles
            SnowfallView()
                .opacity(appState.environmentScene == .night ? 0.7 : 0.5)
                .allowsHitTesting(false)
            // Soft glow at the top to suggest sky/horizon
            RadialGradient(
                colors: [IcyPalette.pure.opacity(0.6), .clear],
                center: .top,
                startRadius: 20,
                endRadius: 380
            )
            .ignoresSafeArea()
            .opacity(appState.environmentScene == .night ? 0.15 : 0.55)
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Snowfall

struct SnowfallView: View {
    private let flakes: [Flake] = (0..<28).map { _ in Flake.random() }
    @State private var animate = false

    struct Flake: Identifiable {
        let id = UUID()
        var x: CGFloat
        var size: CGFloat
        var duration: Double
        var delay: Double
        var opacity: Double

        static func random() -> Flake {
            Flake(
                x: CGFloat.random(in: 0...1),
                size: CGFloat.random(in: 3...7),
                duration: Double.random(in: 6...14),
                delay: Double.random(in: 0...6),
                opacity: Double.random(in: 0.35...0.85)
            )
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(flakes) { flake in
                    Circle()
                        .fill(IcyPalette.pure)
                        .frame(width: flake.size, height: flake.size)
                        .opacity(flake.opacity)
                        .position(
                            x: flake.x * geo.size.width,
                            y: animate ? geo.size.height + 20 : -20
                        )
                        .animation(
                            .linear(duration: flake.duration)
                                .repeatForever(autoreverses: false)
                                .delay(flake.delay),
                            value: animate
                        )
                        .blur(radius: 0.4)
                }
            }
            .onAppear { animate = true }
        }
    }
}

// MARK: - Card

struct IcyCard<Content: View>: View {
    var padding: CGFloat = 16
    let content: () -> Content

    init(padding: CGFloat = 16, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(IcyPalette.pure.opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(IcyPalette.pure.opacity(0.9), lineWidth: 1)
                    )
                    .shadow(color: IcyPalette.cold.opacity(0.18), radius: 18, x: 0, y: 10)
            )
    }
}

// MARK: - Primary / Secondary Buttons

struct IcyPrimaryButtonStyle: ButtonStyle {
    var icon: String? = nil
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 10) {
            if let icon = icon {
                Image(systemName: icon)
            }
            configuration.label
                .font(IcyFont.body(16, weight: .semibold))
        }
        .foregroundColor(IcyPalette.pure)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            LinearGradient(colors: [IcyPalette.deepAccent, IcyPalette.accent],
                           startPoint: .leading, endPoint: .trailing)
        )
        .cornerRadius(18)
        .shadow(color: IcyPalette.deepAccent.opacity(0.35), radius: 12, x: 0, y: 6)
        .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct IcySecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(IcyFont.body(16, weight: .semibold))
            .foregroundColor(IcyPalette.text)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(IcyPalette.pure.opacity(0.85))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(IcyPalette.line, lineWidth: 1)
            )
            .cornerRadius(18)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct IcyGhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(IcyFont.body(15, weight: .medium))
            .foregroundColor(IcyPalette.deepAccent)
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Text Field

struct IcyTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: UITextAutocapitalizationType = .none

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(IcyFont.body(13, weight: .semibold))
                .foregroundColor(IcyPalette.muted)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon)
                        .foregroundColor(IcyPalette.deepAccent)
                }
                Group {
                    if isSecure {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .keyboardType(keyboardType)
                            .autocapitalization(autocapitalization)
                            .disableAutocorrection(true)
                    }
                }
                .font(IcyFont.body(16))
                .foregroundColor(IcyPalette.text)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(IcyPalette.pure)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(IcyPalette.line, lineWidth: 1)
            )
            .cornerRadius(14)
        }
    }
}

// MARK: - Section Header

struct IcySectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var trailing: AnyView? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(IcyFont.display(20, weight: .bold))
                    .foregroundColor(IcyPalette.text)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(IcyFont.body(13))
                        .foregroundColor(IcyPalette.muted)
                }
            }
            Spacer()
            if let trailing = trailing {
                trailing
            }
        }
    }
}

// MARK: - Chip

struct IcyChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(IcyFont.body(13, weight: .semibold))
                .foregroundColor(isSelected ? IcyPalette.pure : IcyPalette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? IcyPalette.deepAccent : IcyPalette.pure)
                .overlay(
                    Capsule().stroke(IcyPalette.line.opacity(isSelected ? 0 : 1), lineWidth: 1)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
