//
//  WelcomeView.swift
//  LIFTR
//

import SwiftUI

/// "Meet the friend who quits with you.": all six friends on a bright street.
struct WelcomeView: View {
    var onStart: () -> Void

    /// When each friend's bob starts, so they don't move in step.
    private static let offsets: [Double] = [0.4, 2.1, 3.3, 1.2, 4.2, 2.7]

    var body: some View {
        VStack(spacing: 0) {
            header
                .frame(height: 430)

            VStack(alignment: .leading, spacing: 12) {
                Text("Meet the friend who quits with you.")
                    .font(.liftr(32, .semibold, relativeTo: .largeTitle))
                    .tracking(-1.3)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Pick a little friend. When you smoke, they feel it. As you cut down, they get stronger and your city clears up.")
                    .font(.liftr(16, relativeTo: .body))
                    .foregroundStyle(Palette.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 18)

            Spacer(minLength: 16)

            Button(action: onStart) {
                PrimaryButtonLabel(title: "Get started", trailingImage: "arrow.right")
            }
            .buttonStyle(.pressable)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(Palette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        ZStack(alignment: .bottom) {
            CityView(stage: .thriving, framing: .welcome)
                .overlay(alignment: .bottom) {
                    LinearGradient(colors: [Palette.background.opacity(0), Palette.background], startPoint: .top, endPoint: .bottom)
                        .frame(height: 56)
                }
                .ignoresSafeArea(edges: .top)

            VStack {
                Image("LiftrLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 20)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .background(Color.white.opacity(0.92), in: Capsule())
                    .shadow(color: Color(hex: 0x281E6E, opacity: 0.25), radius: 10, y: 6)
                    .accessibilityLabel("LIFTR")
                Spacer()
            }
            .padding(.top, 8)

            HStack(alignment: .bottom, spacing: -9) {
                ForEach(Array(Friend.allCases.enumerated()), id: \.element) { index, friend in
                    BobbingFigure(image: friend.standingImage, offset: Self.offsets[index])
                        .frame(height: 150)
                }
            }
            .padding(.bottom, 4)
            .accessibilityElement()
            .accessibilityLabel("Six felt toy friends standing together on a bright city street")
        }
    }
}

/// A standing friend with the gentle idle bob, for rows of friends.
struct BobbingFigure: View {
    var image: Image
    var offset: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let progress = Keyframes.phase(context.date.timeIntervalSinceReferenceDate, period: 5, offset: offset)
            image
                .resizable()
                .scaledToFit()
                .scaleEffect(x: 1, y: Keyframes.value([(0, 1), (0.5, 1.012), (1, 1)], at: progress), anchor: FriendMotion.anchor)
                .offset(y: Keyframes.value([(0, 0), (0.5, -2), (1, 0)], at: progress))
        }
    }
}
