//
//  LiftrTabBar.swift
//  LIFTR
//

import SwiftUI

/// The floating tab bar, with the round Log button in the middle.
struct LiftrTabBar: View {
    /// Room screens leave at the bottom so their content can scroll clear of the bar.
    static let clearance: CGFloat = 88

    @Binding var selection: AppRouter.Tab

    var body: some View {
        HStack(spacing: 0) {
            item(.home, title: "Home", symbol: "house")
            item(.coach, title: "Coach", symbol: "bubble.left")
            logItem
            item(.progress, title: "Progress", symbol: "chart.line.uptrend.xyaxis")
            item(.circle, title: "Circle", symbol: "person.2")
        }
        .padding(.horizontal, 6)
        .frame(height: 68)
        .background(Palette.card, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.cardBorder, lineWidth: 1))
        .shadow(color: Color(hex: 0x281E6E, opacity: 0.16), radius: 14, y: 10)
        .padding(.horizontal, 14)
    }

    private func item(_ tab: AppRouter.Tab, title: String, symbol: String) -> some View {
        let isSelected = selection == tab
        return Button {
            selection = tab
        } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                    .frame(height: 22)
                Text(title)
                    .font(.liftr(11, isSelected ? .semibold : .medium, relativeTo: .caption2))
            }
            .foregroundStyle(isSelected ? Palette.accentDeep : Palette.inkSecondary)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 8)
            .frame(height: 54, alignment: .bottom)
            .background(isSelected ? Palette.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var logItem: some View {
        let isSelected = selection == .log
        return Button {
            selection = .log
        } label: {
            VStack(spacing: 3) {
                Image(systemName: "plus")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: 50, height: 50)
                    .background(Palette.accent, in: Circle())
                    .overlay(Circle().strokeBorder(Palette.background, lineWidth: 3))
                    .background {
                        // A soft ring around the button while the Log tab is open.
                        if isSelected { Circle().strokeBorder(Palette.accentRing, lineWidth: 2.5).padding(-2.5) }
                    }
                    .shadow(color: Palette.accent.opacity(0.5), radius: 8, y: 6)
                Text("Log")
                    .font(.liftr(11, .semibold, relativeTo: .caption2))
                    .foregroundStyle(isSelected ? Palette.accentDeep : Palette.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 8)
            .frame(height: 54, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("Log")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
