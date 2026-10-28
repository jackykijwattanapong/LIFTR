//
//  FriendStage.swift
//  LIFTR
//

import SwiftUI

/// The friend and their street mirror the habit in five stages that follow the LIFTR Score.
/// See `RecoveryProgress.stage` for how a slip moves the friend back at most one step.
enum FriendStage: Int, CaseIterable, Identifiable, Comparable {
    case smoking = 1
    case cuttingDown
    case recovering
    case healthy
    case thriving

    var id: Int { rawValue }

    static func < (lhs: FriendStage, rhs: FriendStage) -> Bool { lhs.rawValue < rhs.rawValue }

    /// The stage a score alone would put the friend at.
    init(score: Int) {
        self = Self.allCases.last { score >= $0.scoreRange.lowerBound } ?? .smoking
    }

    var scoreRange: ClosedRange<Int> {
        switch self {
        case .smoking: 300...449
        case .cuttingDown: 450...579
        case .recovering: 580...669
        case .healthy: 670...749
        case .thriving: 750...850
        }
    }

    var next: FriendStage? { FriendStage(rawValue: rawValue + 1) }
    var previous: FriendStage? { FriendStage(rawValue: rawValue - 1) }

    var title: String {
        switch self {
        case .smoking: "Smoking"
        case .cuttingDown: "Cutting down"
        case .recovering: "Recovering"
        case .healthy: "Healthy"
        case .thriving: "Thriving"
        }
    }

    /// How the friend feels, for "… is feeling … today" in the voice agent's greeting.
    var mood: String {
        switch self {
        case .smoking: "a little worn out"
        case .cuttingDown: "sleepy but hopeful"
        case .recovering: "brighter"
        case .healthy: "healthy"
        case .thriving: "wonderful"
        }
    }

    /// One line about this stage, for the city on the Progress screen.
    var pathLine: String {
        switch self {
        case .smoking: "Coughing in the smog. The street turns grey when you smoke."
        case .cuttingDown: "Warm tea instead of a cigarette. The haze is thinning."
        case .recovering: "Clear air, big stretches. The sky turns lavender."
        case .healthy: "Bright eyes, a real smile. Windows light up again."
        case .thriving: "The whole street is back: trees, rooftop gardens, waves hello."
        }
    }

    /// What the friend says on Home when there's nothing more specific to say.
    var homeLine: String {
        switch self {
        case .smoking: "I'm a little worn out, and the air is heavy. Let's just notice today. No pressure."
        case .cuttingDown: "The smog over our street is thinning. Slow and steady counts."
        case .recovering: "The sky over our street is opening up. I just had the best stretch."
        case .healthy: "The air is so clear I can see the whole block. You did that."
        case .thriving: "Our whole street came back to life. Thanks for sticking with me."
        }
    }

    /// The little dot next to the stage name on Home.
    var dotColor: Color {
        switch self {
        case .smoking: Color(hex: 0xA39A8C)
        case .cuttingDown: Color(hex: 0xA7A0BF)
        case .recovering: Color(hex: 0x9C95E6)
        case .healthy: Color(hex: 0x7F72E0)
        case .thriving: Color(hex: 0x6A5AD8)
        }
    }

    /// For friends with only one pose, the harder stages look a little washed out.
    var fallbackSaturation: Double {
        switch self {
        case .smoking: 0.55
        case .cuttingDown: 0.75
        case .recovering: 0.9
        case .healthy, .thriving: 1
        }
    }

    var fallbackBrightness: Double {
        switch self {
        case .smoking: -0.04
        case .cuttingDown: -0.02
        case .recovering, .healthy, .thriving: 0
        }
    }
}
