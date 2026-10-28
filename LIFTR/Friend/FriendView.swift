//
//  FriendView.swift
//  LIFTR
//

import SwiftUI

/// The user's friend, standing, with a small idle animation for the stage: a cough at stage 1,
/// a gentle bob in between, little hops when thriving. Pass `friend` to show a particular one;
/// otherwise it's the friend the user picked.
struct FriendView: View {
    enum Mode {
        /// The stage's idle animation.
        case idle
        /// No movement, for small thumbnails.
        case still
        /// Slow in-and-out breathing that matches the craving help exercise.
        case breathe
    }

    var stage: FriendStage
    var mode: Mode = .idle
    var friend: Friend?

    @Environment(Companion.self) private var companion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let who = friend ?? companion.friend
        let isStill = mode == .still || reduceMotion
        GeometryReader { proxy in
            // The design's motion is drawn for a friend 190 points tall.
            let unit = proxy.size.height / 190
            TimelineView(.animation(paused: isStill)) { context in
                let motion = FriendMotion(
                    time: context.date.timeIntervalSinceReferenceDate,
                    stage: stage,
                    mode: isStill ? .still : mode
                )
                who.bodyImage(at: stage)
                    .resizable()
                    .scaledToFit()
                    .moodTint(friend: who, stage: stage)
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
                    .scaleEffect(x: motion.scaleX, y: motion.scaleY, anchor: FriendMotion.anchor)
                    .rotationEffect(.degrees(motion.rotation), anchor: FriendMotion.anchor)
                    .offset(y: motion.lift * unit)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(companion.displayName), \(who.title), \(stage.title.lowercased())")
    }
}

/// The friend's face in a round frame, for avatars next to messages.
struct FriendAvatar: View {
    var stage: FriendStage
    var size: CGFloat = 44
    var friend: Friend?

    @Environment(Companion.self) private var companion

    var body: some View {
        let who = friend ?? companion.friend
        who.headImage(at: stage)
            .resizable()
            .scaledToFill()
            .moodTint(friend: who, stage: stage)
            .frame(width: size, height: size)
            .background(Palette.accentSoft)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Palette.avatarLine, lineWidth: 1))
            .accessibilityHidden(true)
    }
}

extension View {
    /// Friends without art for every stage look a little washed out on the harder ones.
    func moodTint(friend: Friend, stage: FriendStage) -> some View {
        let muted = !friend.hasStageArt
        return saturation(muted ? stage.fallbackSaturation : 1)
            .brightness(muted ? stage.fallbackBrightness : 0)
    }
}

/// The design's idle animations (`fr-sick`, `fr-bob`, `fr-hop`, `fr-breathe`) as plain numbers.
struct FriendMotion {
    /// Transforms pivot near the friend's feet.
    static let anchor = UnitPoint(x: 0.5, y: 0.96)

    var lift: Double = 0
    var scaleX: Double = 1
    var scaleY: Double = 1
    var rotation: Double = 0

    init(time: TimeInterval, stage: FriendStage, mode: FriendView.Mode) {
        switch mode {
        case .still:
            break
        case .breathe:
            // In for 4 seconds, hold for 1, out for 5.
            let p = Keyframes.phase(time, period: 10)
            let scale = Keyframes.value([(0, 0.97), (0.4, 1.04), (0.5, 1.04), (1, 0.97)], at: p)
            scaleX = scale
            scaleY = scale
        case .idle:
            switch stage {
            case .smoking:
                // A small cough now and then.
                let p = Keyframes.phase(time, period: 5)
                rotation = Keyframes.value([(0, 0), (0.18, -1.2), (0.22, 1), (0.26, -0.8), (0.32, 0), (0.6, 0.6), (1, 0)], at: p)
                lift = Keyframes.value([(0, 0), (0.18, 1), (0.22, 0), (0.26, 1), (0.32, 0), (0.6, 1), (1, 0)], at: p)
            case .thriving:
                // Little hops.
                let p = Keyframes.phase(time, period: 3.2)
                lift = Keyframes.value([(0, 0), (0.07, 1), (0.17, -14), (0.27, 0), (1, 0)], at: p)
                scaleX = Keyframes.value([(0, 1), (0.07, 1.03), (0.17, 0.98), (0.27, 1.03), (0.36, 1), (1, 1)], at: p)
                scaleY = Keyframes.value([(0, 1), (0.07, 0.96), (0.17, 1.03), (0.27, 0.96), (0.36, 1), (1, 1)], at: p)
            case .cuttingDown, .recovering, .healthy:
                let p = Keyframes.phase(time, period: stage == .healthy ? 4.2 : 5.5)
                lift = Keyframes.value([(0, 0), (0.5, -2), (1, 0)], at: p)
                scaleY = Keyframes.value([(0, 1), (0.5, 1.012), (1, 1)], at: p)
            }
        }
    }
}
