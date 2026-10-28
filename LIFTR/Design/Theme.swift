//
//  Theme.swift
//  LIFTR
//
//  Colours, type and small shared pieces from the LIFTR "Breathing City" design.
//

import SwiftUI

extension Color {
    /// `Color(hex: 0x6A5AD8)`
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// The design's palette. Light only: the app sets `.preferredColorScheme(.light)`.
enum Palette {
    // Surfaces
    static let background = Color(hex: 0xF6F4FB)
    static let card = Color.white
    static let cardBorder = Color(hex: 0x0A0E24, opacity: 0.08)
    static let divider = Color(hex: 0x0A0E24, opacity: 0.07)
    /// Bubble and field outlines.
    static let hairline = Color(hex: 0x0A0E24, opacity: 0.1)
    static let dashed = Color(hex: 0xDCD6EE)
    static let chipBorder = Color(hex: 0xDDD6F0)
    /// The track behind the Text / Voice switch.
    static let segment = Color(hex: 0xECE8F8)

    // Text
    static let ink = Color(hex: 0x0A0E24)
    static let inkSecondary = Color(hex: 0x5B5F73)
    static let inkBody = Color(hex: 0x3A3E55)

    // The LIFTR purple
    static let accent = Color(hex: 0x6A5AD8)
    static let accentDeep = Color(hex: 0x4E3FB8)
    static let accentInk = Color(hex: 0x2C2A6E)
    static let accentSoft = Color(hex: 0xEEEAFB)
    static let accentWash = Color(hex: 0xF4F2FB)
    static let accentLine = Color(hex: 0xDCD5F6)
    static let accentRing = Color(hex: 0xB9AFF0)
    static let onAccent = Color.white
    /// Hairline around the friend's avatar.
    static let avatarLine = Color(hex: 0x6A5AD8, opacity: 0.25)

    // Warm notes: family, mornings, slips
    static let warm = Color(hex: 0xF5ECDD)
    static let warmInk = Color(hex: 0x6B4F2A)
    static let warmStrong = Color(hex: 0xE5C99B)
    static let warmDeep = Color(hex: 0x8A5A26)
    static let warmDot = Color(hex: 0xC08E4F)
    static let slip = Color(hex: 0xB07A3C)
    static let familyAvatar = Color(hex: 0xF1E3CC)

    // States
    static let joinedText = Color(hex: 0x2C6B3A)
    static let joinedBackground = Color(hex: 0xE5F1E2)
    static let disabled = Color(hex: 0xE4E0F3)
    static let onDisabled = Color(hex: 0x4F4A6E)
    static let toast = Color(hex: 0x1B1E3A)
    static let barIdle = Color(hex: 0xE3E0EE)
    static let waveIdle = Color(hex: 0xD9D4EA)

    // LIFTR Care
    static let navy = Color(hex: 0x0A0E24)
    static let lavender = Color(hex: 0xC9A6E8)
}

extension Font {
    /// Geist, the design's UI face. Scales with Dynamic Type relative to `style`.
    static func liftr(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        let name: String
        if weight == .bold || weight == .heavy || weight == .black {
            name = "Geist-Bold"
        } else if weight == .semibold {
            name = "Geist-SemiBold"
        } else if weight == .medium {
            name = "Geist-Medium"
        } else {
            name = "Geist-Regular"
        }
        return .custom(name, size: size, relativeTo: style)
    }

    /// What the friend says, in speech bubbles and on Coach.
    static func bubble(_ size: CGFloat = 15, bold: Bool = false) -> Font {
        liftr(size, bold ? .semibold : .regular, relativeTo: .body)
    }
}

// MARK: - Shapes and surfaces

/// The friend's speech bubble: rounded, with a small tail corner at the bottom left.
struct BubbleShape: Shape {
    var radius: CGFloat = 22

    func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(
            topLeadingRadius: radius,
            bottomLeadingRadius: 6,
            bottomTrailingRadius: radius,
            topTrailingRadius: radius,
            style: .continuous
        )
        .path(in: rect)
    }
}

/// The user's own bubble in Coach: tail corner at the bottom right.
struct MyBubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(
            topLeadingRadius: 20,
            bottomLeadingRadius: 20,
            bottomTrailingRadius: 6,
            topTrailingRadius: 20,
            style: .continuous
        )
        .path(in: rect)
    }
}

extension View {
    /// White card with a hairline border, used for most sections.
    func liftrCard(radius: CGFloat = 24, fill: Color = Palette.card) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Palette.cardBorder, lineWidth: 1))
    }

    /// Text in one of the friend's speech bubbles.
    func friendBubble(radius: CGFloat = 22) -> some View {
        font(.bubble())
            .foregroundStyle(Palette.ink)
            .lineSpacing(3)
            .background(Color.white, in: BubbleShape(radius: radius))
            .overlay(BubbleShape(radius: radius).stroke(Palette.hairline, lineWidth: 1))
    }

    /// The soft purple shadow under the main buttons.
    func accentShadow(_ isOn: Bool = true) -> some View {
        shadow(color: isOn ? Palette.accent.opacity(0.45) : .clear, radius: 10, y: 9)
    }

    /// Leaves room at the bottom for the floating tab bar.
    func tabBarClearance() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: LiftrTabBar.clearance) }
    }
}

/// Buttons shrink a touch when pressed, like the prototype's `.lf-press`.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}

/// The big purple pill used for the main action on a screen.
struct PrimaryButtonLabel: View {
    var title: String
    var systemImage: String?
    var trailingImage: String?
    var height: CGFloat = 56
    var isEnabled = true

    var body: some View {
        HStack(spacing: 9) {
            if let systemImage {
                Image(systemName: systemImage).font(.system(size: 18, weight: .semibold))
            }
            Text(title)
            if let trailingImage {
                Image(systemName: trailingImage).font(.system(size: 16, weight: .semibold))
            }
        }
        .font(.liftr(17, .semibold, relativeTo: .headline))
        .foregroundStyle(isEnabled ? Palette.onAccent : Palette.onDisabled)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(isEnabled ? Palette.accent : Palette.disabled, in: Capsule())
        .accentShadow(isEnabled)
    }
}

/// A round white button with an icon, like Back or Close.
struct CircleIconButton: View {
    var systemImage: String
    var label: String
    var fill: Color = Palette.card
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Palette.ink)
                .frame(width: 44, height: 44)
                .background(fill, in: Circle())
                .overlay(Circle().strokeBorder(Palette.cardBorder, lineWidth: 1))
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
    }
}

// MARK: - Small shared pieces

/// "A slip moves Pip back one step at most." with the leaf icon.
struct LeafNote: View {
    var text: String

    var body: some View {
        HStack(alignment: .center, spacing: 7) {
            Image(systemName: "leaf")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.accent)
            Text(text)
                .font(.liftr(13, relativeTo: .footnote))
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Small rounded label like "+18 this week".
struct Pill: View {
    var text: String
    var foreground = Palette.accentDeep
    var background = Palette.accentSoft

    var body: some View {
        Text(text)
            .font(.liftr(12, .semibold, relativeTo: .caption))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(background, in: Capsule())
    }
}

/// A tag button that can be toggled, used for triggers, name ideas and invite options.
struct ChoiceChip: View {
    var label: String
    var isOn: Bool
    var height: CGFloat = 44
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.liftr(14, .medium, relativeTo: .subheadline))
                .foregroundStyle(isOn ? Palette.onAccent : Palette.ink)
                .padding(.horizontal, 16)
                .frame(height: height)
                .background(isOn ? Palette.accent : Palette.card, in: Capsule())
                .overlay(Capsule().strokeBorder(isOn ? Palette.accent : Palette.chipBorder, lineWidth: 1.5))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Voice-note style bars. `progress` (0...1) colours the played part.
struct WaveformBars: View {
    static let pattern: [CGFloat] = [6, 10, 15, 9, 17, 21, 13, 8, 14, 19, 11, 7, 12, 17, 21, 15, 9, 11, 17, 13, 7, 10, 15, 19, 12, 8, 6, 9]

    var count = 28
    var progress: Double = 0
    var idle = Palette.waveIdle
    var played = Palette.accent
    var maxHeight: CGFloat = 22

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<count, id: \.self) { index in
                let height = Self.pattern[index % Self.pattern.count] * maxHeight / 22
                RoundedRectangle(cornerRadius: 2)
                    .fill(Double(index) / Double(count) < progress ? played : idle)
                    .frame(width: 3, height: height)
            }
        }
        .frame(height: maxHeight)
        .accessibilityHidden(true)
    }
}

/// Lays children out left to right and wraps onto new lines, for chip groups.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = self.rows(for: subviews, width: proposal.width ?? .infinity)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(for subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

// MARK: - Motion

enum Keyframes {
    /// Interpolates `(progress, value)` keyframes with an ease-in-out on each segment, like CSS keyframes.
    static func value(_ frames: [(Double, Double)], at progress: Double) -> Double {
        guard let first = frames.first, let last = frames.last else { return 0 }
        if progress <= first.0 { return first.1 }
        for index in 1..<frames.count {
            let (end, endValue) = frames[index]
            if progress <= end {
                let (start, startValue) = frames[index - 1]
                let t = end > start ? (progress - start) / (end - start) : 1
                let eased = t * t * (3 - 2 * t)
                return startValue + (endValue - startValue) * eased
            }
        }
        return last.1
    }

    /// Where a looping animation of `period` seconds is at `time`, from 0 to 1.
    static func phase(_ time: TimeInterval, period: Double, offset: Double = 0) -> Double {
        let value = (time + offset).truncatingRemainder(dividingBy: period) / period
        return value < 0 ? value + 1 : value
    }
}
