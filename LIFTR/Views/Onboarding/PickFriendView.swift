//
//  PickFriendView.swift
//  LIFTR
//

import SwiftUI

/// Choose your friend: the six friends, with the one you tap standing on their street.
struct PickFriendView: View {
    var onNext: () -> Void

    @Environment(Companion.self) private var companion

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        let selected = companion.friend
        ScrollView {
            VStack(spacing: 14) {
                SetupHeader(step: 1)
                SetupTitle(
                    title: "Choose your friend",
                    subtitle: "Pick the one who feels like you. They'll stay by your side the whole way."
                )

                VStack(spacing: 10) {
                    CityView(stage: .healthy, framing: .picker)
                        .frame(height: 262)
                        .overlay(alignment: .bottom) {
                            selected.standingImage
                                .resizable()
                                .scaledToFit()
                                .frame(height: 204)
                                .padding(.bottom, 8)
                                .id(selected)
                                .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .opacity), removal: .opacity))
                                .accessibilityLabel("\(selected.title): \(selected.looks)")
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .shadow(color: Color(hex: 0x281E6E, opacity: 0.18), radius: 16, y: 14)

                    VStack(spacing: 2) {
                        Text(selected.title)
                            .font(.liftr(20, .semibold, relativeTo: .title3))
                            .tracking(-0.4)
                            .foregroundStyle(Palette.ink)
                        Text(selected.trait)
                            .font(.liftr(15, relativeTo: .body))
                            .foregroundStyle(Palette.inkSecondary)
                    }
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 46)
                }

                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(Friend.allCases) { friend in
                        friendButton(friend, isSelected: friend == selected)
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Friends")
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 16)
            .animation(.spring(duration: 0.45, bounce: 0.25), value: selected)
        }
        .scrollIndicators(.hidden)
        .background(Palette.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 6) {
                Button {
                    companion.save()
                    onNext()
                } label: {
                    PrimaryButtonLabel(title: "Choose \(selected.title)")
                }
                .buttonStyle(.pressable)
                Text("You can switch friends any time.")
                    .font(.liftr(12, relativeTo: .caption))
                    .foregroundStyle(Palette.inkSecondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(Palette.background)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func friendButton(_ friend: Friend, isSelected: Bool) -> some View {
        Button {
            companion.friend = friend
        } label: {
            VStack(spacing: 5) {
                friend.avatarImage
                    .resizable()
                    .scaledToFill()
                    .frame(width: 54, height: 54)
                    .background(isSelected ? Color.white : Color(hex: 0xF1EEF9))
                    .clipShape(Circle())
                Text(friend.shortName)
                    .font(.liftr(13, .semibold, relativeTo: .footnote))
                    .foregroundStyle(isSelected ? Palette.accentInk : Palette.inkBody)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 92)
            .background(isSelected ? Palette.accentSoft : Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(isSelected ? Palette.accent : Color(hex: 0x0A0E24, opacity: 0.07), lineWidth: 2)
            )
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Palette.onAccent)
                        .frame(width: 22, height: 22)
                        .background(Palette.accent, in: Circle())
                        .padding(.top, 7)
                        .padding(.trailing, 9)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(friend.title)
        .accessibilityHint(friend.trait)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
