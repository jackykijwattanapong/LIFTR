//
//  NameFriendView.swift
//  LIFTR
//

import SwiftUI

/// Name your friend, and see how they mirror what you log.
struct NameFriendView: View {
    @Environment(Companion.self) private var companion
    @FocusState private var isTyping: Bool
    /// Counts edits so the friend's reply fades in again each time.
    @State private var edits = 0

    static let maxLength = 16
    private static let ideas = ["Pip", "Juno", "Kit", "Bo", "Remy"]

    private var typed: String { companion.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// "Pip", or "your friend" while the field is empty.
    private var who: String { typed.isEmpty ? "your friend" : typed }

    private var bubble: String {
        guard edits > 0 else {
            let kind = companion.friend.title.replacingOccurrences(of: "The ", with: "")
            return "Hi! I'm your \(kind). What should I be called?"
        }
        return typed.isEmpty ? "Take your time. Any name works." : "\(typed). I love it! We’ve got this together."
    }

    var body: some View {
        @Bindable var companion = companion
        ScrollView {
            VStack(spacing: 14) {
                SetupHeader(step: 2)
                SetupTitle(title: "Name your friend", subtitle: "This is who you'll check in with every day.")

                HStack(alignment: .bottom, spacing: 10) {
                    FriendAvatar(stage: .healthy, size: 52)
                    Text(bubble)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .friendBubble()
                        .id(edits)
                        .transition(.opacity.combined(with: .offset(y: 10)))
                        .accessibilityAddTraits(.updatesFrequently)
                }
                .padding(.horizontal, 2)
                .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.55), value: edits)

                VStack(alignment: .leading, spacing: 10) {
                    TextField("", text: $companion.name, prompt: Text("Type a name").foregroundColor(Color(hex: 0x8B8FA3)))
                        .font(.liftr(20, .semibold, relativeTo: .title3))
                        .foregroundStyle(Palette.ink)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($isTyping)
                        .padding(.horizontal, 18)
                        .frame(height: 58)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.accent, lineWidth: 2))
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.accentSoft).padding(-4))
                        .accessibilityLabel("Friend's name")
                        .onChange(of: companion.name) { _, newValue in
                            if newValue.count > Self.maxLength {
                                self.companion.name = String(newValue.prefix(Self.maxLength))
                            }
                            edits = max(edits, 1)
                        }

                    FlowLayout(spacing: 8) {
                        ForEach(Self.ideas, id: \.self) { idea in
                            ChoiceChip(label: idea, isOn: typed.caseInsensitiveCompare(idea) == .orderedSame) {
                                self.companion.name = idea
                                edits += 1
                            }
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Name ideas")
                }

                howItWorks
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                isTyping = false
                self.companion.finishSetup()
            } label: {
                PrimaryButtonLabel(title: "Start with \(typed.isEmpty ? Companion.defaultName : typed)", trailingImage: "arrow.right")
            }
            .buttonStyle(.pressable)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(Palette.background)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How \(who) works")
                .font(.liftr(16, .semibold, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 2)
            HStack(alignment: .top, spacing: 10) {
                figure(stage: .smoking, title: "When you smoke", line: "\(who.capitalizedFirst) coughs and the air turns grey.")
                figure(stage: .thriving, title: "As you cut down", line: "\(who.capitalizedFirst) perks up and the city comes back.")
            }
            LeafNote(text: "A slip is one step back, never back to the start.")
                .padding(.horizontal, 2)
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .liftrCard(radius: 26)
    }

    private func figure(stage: FriendStage, title: String, line: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            CityView(stage: stage, framing: .small)
                .frame(height: 180)
                .overlay(alignment: .bottom) {
                    FriendView(stage: stage)
                        .frame(width: 77, height: 120)
                        .padding(.bottom, 11)
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.liftr(14, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                Text(line)
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension String {
    /// "your friend" → "Your friend", for the start of a sentence.
    var capitalizedFirst: String {
        guard let first else { return self }
        return String(first).uppercased() + String(dropFirst())
    }
}
