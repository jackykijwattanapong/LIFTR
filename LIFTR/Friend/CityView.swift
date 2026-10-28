//
//  CityView.swift
//  LIFTR
//

import SwiftUI

/// The friend's street, the "Breathing City". Grey with smog when the user smokes; as they cut
/// down the air clears, trees and windows come back, the sky turns lavender and the LIFTR orb rises.
struct CityView: View {
    /// Where the street art and the orb sit, in the design's points for a frame `width` wide.
    /// Everything scales with the real width, so the same framing works on every phone.
    struct Framing {
        var width: CGFloat
        var artWidth: CGFloat
        /// Left edge of the art. Negative values crop it.
        var artX: CGFloat
        /// Bottom edge of the art above the frame's bottom. Negative values crop it.
        var artBottom: CGFloat
        /// Centre of the orb, or nil for none.
        var orb: CGPoint?
        var orbSize: CGFloat = 0

        static let welcome = Framing(width: 390, artWidth: 560, artX: -85, artBottom: -12, orb: CGPoint(x: 320, y: 118), orbSize: 60)
        static let picker = Framing(width: 358, artWidth: 360, artX: -1, artBottom: -30, orb: CGPoint(x: 306, y: 40), orbSize: 40)
        static let home = Framing(width: 358, artWidth: 400, artX: -21, artBottom: -20, orb: CGPoint(x: 48, y: 42), orbSize: 50)
        static let craving = Framing(width: 390, artWidth: 520, artX: -65, artBottom: -3, orb: nil)
        static let small = Framing(width: 158, artWidth: 220, artX: -31, artBottom: -6, orb: CGPoint(x: 126, y: 28), orbSize: 28)
        static let preview = Framing(width: 150, artWidth: 290, artX: -70, artBottom: -14, orb: CGPoint(x: 124, y: 24), orbSize: 28)
        static let thumbnail = Framing(width: 96, artWidth: 200, artX: -52, artBottom: -14, orb: nil)
    }

    var stage: FriendStage
    var framing: Framing

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / framing.width
            let look = CityLook(stage: stage)
            let artWidth = framing.artWidth * scale
            let artHeight = artWidth * 0.75
            let artCenter = CGPoint(
                x: framing.artX * scale + artWidth / 2,
                y: proxy.size.height - framing.artBottom * scale - artHeight / 2
            )
            ZStack {
                LinearGradient(stops: look.sky, startPoint: .top, endPoint: .bottom)
                if let orb = framing.orb, framing.orbSize > 0, look.orbOpacity > 0 {
                    BrandOrb(size: framing.orbSize * scale, glow: look.glow)
                        .opacity(look.orbOpacity)
                        .position(x: orb.x * scale, y: orb.y * scale)
                }
                Image("CityBase")
                    .resizable()
                    .frame(width: artWidth, height: artHeight)
                    .position(artCenter)
                Image("CityGreen")
                    .resizable()
                    .frame(width: artWidth, height: artHeight)
                    .opacity(look.green)
                    .position(artCenter)
                Image("CitySmog")
                    .resizable()
                    .frame(width: artWidth, height: artHeight)
                    .opacity(look.smog)
                    .position(artCenter)
                LinearGradient(colors: [look.hazeTop, look.hazeBottom], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .clipped()
        .animation(.easeInOut(duration: 1.3), value: stage)
        .accessibilityHidden(true)
    }
}

/// How the street looks at each stage, from the design's `City` component.
private struct CityLook {
    var sky: [Gradient.Stop]
    var orbOpacity: Double
    var glow: Double
    var green: Double
    var smog: Double
    var hazeTop: Color
    var hazeBottom: Color

    init(stage: FriendStage) {
        let skies: [[UInt32]] = [
            [0xADA598, 0xC6BEB1, 0xD8D1C5],
            [0xA9A6BD, 0xC9C3D6, 0xDDD6E2],
            [0x8E9BE3, 0xB9B6EE, 0xE2D8F4],
            [0x7A92E8, 0xABAEF0, 0xE3D7F7],
            [0x6681E4, 0xA1A3EF, 0xEAD8F5],
        ]
        let index = stage.rawValue - 1
        let colors = skies[index]
        sky = [
            Gradient.Stop(color: Color(hex: colors[0]), location: 0),
            Gradient.Stop(color: Color(hex: colors[1]), location: 0.55),
            Gradient.Stop(color: Color(hex: colors[2]), location: 1),
        ]
        orbOpacity = [0, 0.35, 0.85, 1, 1][index]
        glow = [0, 0.2, 0.45, 0.6, 0.75][index]
        green = [0, 0.3, 0.62, 0.9, 1][index]
        smog = [1, 0.55, 0.15, 0, 0][index]
        let haze: [(top: Double, bottom: Double)] = [(0.5, 0.32), (0.28, 0.16), (0.08, 0.04), (0, 0), (0, 0)]
        hazeTop = Color(hex: 0xCDC5B8, opacity: haze[index].top)
        hazeBottom = Color(hex: 0xD6CEC2, opacity: haze[index].bottom)
    }
}

/// The glowing blue-to-lavender LIFTR orb, floating gently.
struct BrandOrb: View {
    var size: CGFloat
    var glow: Double = 0.6

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        Gradient.Stop(color: Color(hex: 0xFFF4FC), location: 0),
                        Gradient.Stop(color: Color(hex: 0xF4DCF8), location: 0.16),
                        Gradient.Stop(color: Color(hex: 0xD3BEF5), location: 0.36),
                        Gradient.Stop(color: Color(hex: 0xA4A6EF), location: 0.6),
                        Gradient.Stop(color: Color(hex: 0x7F8FE6), location: 0.84),
                        Gradient.Stop(color: Color(hex: 0x6A86E4), location: 1),
                    ],
                    center: UnitPoint(x: 0.62, y: 0.3),
                    startRadius: 0,
                    endRadius: size * 0.94
                )
            )
            .frame(width: size, height: size)
            .shadow(color: Color(hex: 0xD6C0F6, opacity: glow), radius: size * 0.35)
            .scaleEffect(floating ? 1.03 : 1)
            .offset(y: floating ? -5 : 0)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) { floating = true }
            }
            .accessibilityHidden(true)
    }
}
