//
//  Friend.swift
//  LIFTR
//

import Foundation
import Observation
import SwiftUI

/// The six best friends to choose from. The friend feels it when the user smokes and gets
/// stronger as they cut down; see `FriendStage`.
enum Friend: String, CaseIterable, Identifiable {
    case chill, smart, cheerleader, caring, sporty, wise

    var id: String { rawValue }

    /// "Chill", under the face in the picker.
    var shortName: String {
        switch self {
        case .chill: "Chill"
        case .smart: "Smart"
        case .cheerleader: "Cheerleader"
        case .caring: "Caring"
        case .sporty: "Sporty"
        case .wise: "Wise"
        }
    }

    /// "The Chill One"
    var title: String {
        switch self {
        case .chill: "The Chill One"
        case .smart: "The Smart One"
        case .cheerleader: "The Cheerleader"
        case .caring: "The Caring One"
        case .sporty: "The Sporty One"
        case .wise: "The Wise One"
        }
    }

    /// One line about who they are, in the picker.
    var trait: String {
        switch self {
        case .chill: "Easygoing. Takes it one day at a time."
        case .smart: "Curious. Loves the science of quitting."
        case .cheerleader: "Celebrates every smoke-free win."
        case .caring: "Checks in, listens, keeps the tea warm."
        case .sporty: "Turns every craving into movement."
        case .wise: "Patient on the hard days. Has been there."
        }
    }

    /// What they look like, for VoiceOver.
    var looks: String {
        switch self {
        case .chill: "curly dark hair, olive tee, khaki pants"
        case .smart: "round glasses, slate-blue tee, grey cuffed shorts"
        case .cheerleader: "high ponytail, mustard tee, cream wide-leg pants"
        case .caring: "black bob, lavender cardigan, holding a mug of tea"
        case .sporty: "curly puff bun, terracotta hoodie, sage leggings"
        case .wise: "salt-and-pepper hair, short beard, sand overshirt"
        }
    }

    /// The Smart One has a drawing for every stage. The others use one pose for now, softened
    /// on the harder stages; add `<Name>Stage1`…`5` art and list them here to give them their own.
    var hasStageArt: Bool { self == .smart }

    private var assetName: String {
        switch self {
        case .chill: "Chill"
        case .smart: "Smart"
        case .cheerleader: "Cheerleader"
        case .caring: "Caring"
        case .sporty: "Sporty"
        case .wise: "Wise"
        }
    }

    /// Standing, as in the picker and on Welcome.
    var standingImage: Image { Image("Friend\(assetName)") }
    /// A round face, as in the picker grid.
    var avatarImage: Image { Image("Avatar\(assetName)") }

    func bodyImage(at stage: FriendStage) -> Image {
        hasStageArt ? Image("\(assetName)Stage\(stage.rawValue)") : standingImage
    }

    func headImage(at stage: FriendStage) -> Image {
        hasStageArt ? Image("\(assetName)Head\(stage.rawValue)") : avatarImage
    }
}

/// The friend the user picked and what they named it. Saved on the phone.
@Observable
final class Companion {
    static let defaultName = "Pip"

    private enum Key {
        static let friend = "companion.friend"
        static let name = "companion.name"
        static let finishedSetup = "companion.finishedSetup"
    }

    var friend: Friend
    /// What the user typed. Can be empty while they're still choosing; use `displayName` to show it.
    var name: String
    private(set) var hasFinishedSetup: Bool

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        friend = Friend(rawValue: defaults.string(forKey: Key.friend) ?? "") ?? .smart
        name = defaults.string(forKey: Key.name) ?? Self.defaultName
        hasFinishedSetup = defaults.bool(forKey: Key.finishedSetup)
    }

    /// The friend's name, never empty.
    var displayName: String { Self.cleaned(name) }

    /// The saved name, for code outside the views, like notifications and the voice partner.
    static var savedName: String { cleaned(UserDefaults.standard.string(forKey: Key.name) ?? defaultName) }

    func save() {
        defaults.set(friend.rawValue, forKey: Key.friend)
        defaults.set(displayName, forKey: Key.name)
    }

    /// Called when the user leaves setup. Home shows from then on.
    func finishSetup() {
        name = displayName
        save()
        hasFinishedSetup = true
        defaults.set(true, forKey: Key.finishedSetup)
    }

    private static func cleaned(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultName : trimmed
    }
}
