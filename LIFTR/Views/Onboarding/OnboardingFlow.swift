//
//  OnboardingFlow.swift
//  LIFTR
//

import SwiftUI

/// First launch: Welcome, choose a friend, name them. Finishing calls `Companion.finishSetup()`,
/// and `ContentView` switches to the tabs.
struct OnboardingFlow: View {
    enum Step: Hashable {
        case pick, name
    }

    @State private var path: [Step] = []

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeView { path.append(.pick) }
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .pick:
                        PickFriendView { path.append(.name) }
                    case .name:
                        NameFriendView()
                    }
                }
        }
    }
}

/// Back button and the two-step progress bar at the top of setup.
struct SetupHeader: View {
    var step: Int
    var steps = 2

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 12) {
            CircleIconButton(systemImage: "chevron.left", label: "Back") { dismiss() }
            HStack(spacing: 6) {
                ForEach(1...steps, id: \.self) { index in
                    Capsule()
                        .fill(index <= step ? Palette.accent : Palette.accentLine)
                        .frame(height: 6)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Setup progress")
            .accessibilityValue("Step \(step) of \(steps)")
            Text("\(step) of \(steps)")
                .font(.liftr(13, .semibold, relativeTo: .footnote))
                .foregroundStyle(Palette.inkSecondary)
                .frame(width: 44, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .frame(height: 44)
    }
}

/// The title and line under it on each setup screen.
struct SetupTitle: View {
    var title: String
    var subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.liftr(28, .semibold, relativeTo: .largeTitle))
                .tracking(-1)
                .foregroundStyle(Palette.ink)
            Text(subtitle)
                .font(.liftr(15, relativeTo: .body))
                .foregroundStyle(Palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }
}
