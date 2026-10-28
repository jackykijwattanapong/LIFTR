//
//  RemindersSheet.swift
//  LIFTR
//

import SwiftUI
import UIKit

/// Opened from the bell on Home: the friend's breather and the daily "How are you feeling?".
struct RemindersSheet: View {
    @Environment(Reminders.self) private var reminders
    @Environment(CheckInStore.self) private var store
    @Environment(Companion.self) private var companion
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        let window = reminders.breatherEnabled ? reminders.breatherWindow : (store.patterns.toughestWindow ?? .afternoon)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Gentle nudges from \(companion.displayName). Answer right from the notification, no need to open the app.")
                        .font(.liftr(15, relativeTo: .body))
                        .foregroundStyle(Palette.inkSecondary)
                        .padding(.horizontal, 4)

                    if reminders.isDenied {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Notifications are off for LIFTR.")
                                .font(.liftr(15, .semibold, relativeTo: .headline))
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                            }
                            .font(.liftr(15, .semibold, relativeTo: .body))
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .liftrCard(fill: Palette.warm)
                    }

                    reminderCard(
                        title: window.breatherName,
                        detail: "\(reminders.breatherSummary(for: window)), just before \(window.label.lowercased()), your toughest time.",
                        preview: "\(window.plural) are usually tough. Want a 1-minute breather with \(companion.displayName)?",
                        isOn: Binding(
                            get: { reminders.breatherEnabled },
                            set: { on in Task { await reminders.setBreather(on, window: window) } }
                        )
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        reminderCard(
                            title: "Daily check-in",
                            detail: "\(companion.displayName) asks how you're feeling. Tap Good, Okay or Craving.",
                            preview: "How are you feeling? Just checking in. One word is enough.",
                            isOn: Binding(
                                get: { reminders.checkInEnabled },
                                set: { on in Task { await reminders.setCheckIn(on) } }
                            )
                        )
                        if reminders.checkInEnabled {
                            DatePicker("Time", selection: checkInTime, displayedComponents: .hourAndMinute)
                                .font(.liftr(15, .medium, relativeTo: .body))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .liftrCard(radius: 18)
                        }
                    }
                }
                .padding(16)
            }
            .background(Palette.background)
            .navigationTitle("Check-ins")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.liftr(16, .semibold, relativeTo: .body))
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task { await reminders.refreshAuthorization() }
    }

    private var checkInTime: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: reminders.checkInMinutes / 60, minute: reminders.checkInMinutes % 60, second: 0, of: .now) ?? .now
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                Task { await reminders.setCheckInMinutes((parts.hour ?? 12) * 60 + (parts.minute ?? 30)) }
            }
        )
    }

    private func reminderCard(title: String, detail: String, preview: String, isOn: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: isOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.liftr(15, .semibold, relativeTo: .headline))
                        .foregroundStyle(Palette.ink)
                    Text(detail)
                        .font(.liftr(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            .tint(Palette.accent)

            HStack(alignment: .top, spacing: 10) {
                FriendAvatar(stage: .healthy, size: 30)
                Text(preview)
                    .font(.liftr(13, .medium, relativeTo: .footnote))
                    .foregroundStyle(Palette.ink)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityLabel("Preview: \(preview)")
        }
        .padding(16)
        .liftrCard()
    }
}
