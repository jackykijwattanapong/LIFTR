//
//  HomeView.swift
//  LIFTR
//

import SwiftUI

/// Home: your friend on their street, what they have to say, today's count and the LIFTR Score.
struct HomeView: View {
    @Environment(CheckInStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(Companion.self) private var companion
    @State private var pokes = 0
    @State private var showingReminders = false

    var body: some View {
        let progress = store.progress
        let day = progress.dayNumber()
        ScrollView {
            VStack(spacing: 10) {
                header(day: day)
                city(stage: progress.stage, day: day)
                friendSays(stage: progress.stage)
                HStack(spacing: 12) {
                    todayCard(progress)
                    scoreCard(progress)
                }
                .fixedSize(horizontal: false, vertical: true)
                cravingButton
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .background(Palette.background)
        .tabBarClearance()
        .sheet(isPresented: $showingReminders) {
            RemindersSheet()
        }
    }

    private func header(day: Int) -> some View {
        HStack {
            HStack(spacing: 12) {
                Image("LiftrLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 20)
                    .accessibilityLabel("LIFTR")
                Text("Day \(day) with \(companion.displayName)")
                    .font(.liftr(13, .medium, relativeTo: .subheadline))
                    .foregroundStyle(Palette.inkSecondary)
            }
            Spacer()
            CircleIconButton(systemImage: "bell", label: "Check-ins and reminders") {
                showingReminders = true
            }
        }
        .frame(height: 44)
        .padding(.leading, 4)
    }

    private func city(stage: FriendStage, day: Int) -> some View {
        CityView(stage: stage, framing: .home)
            .frame(height: 310)
            .overlay(alignment: .bottom) {
                FriendView(stage: stage)
                    .frame(width: 122, height: 190)
                    .padding(.bottom, 4)
            }
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 6) {
                    badge {
                        Text("Day \(day)").font(.liftr(13, .semibold, relativeTo: .footnote))
                    }
                    badge {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(stage.dotColor)
                                .frame(width: 9, height: 9)
                            Text("Stage \(stage.rawValue) · \(stage.title)").font(.liftr(13, .medium, relativeTo: .footnote))
                        }
                    }
                }
                .padding(14)
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: Color(hex: 0x281E6E, opacity: 0.16), radius: 18, y: 16)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(duration: 0.5)) { pokes += 1 }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Say hi to \(companion.displayName)")
    }

    private func badge<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(Color.white.opacity(0.88), in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.cardBorder, lineWidth: 1))
    }

    private func friendSays(stage: FriendStage) -> some View {
        let message = homeMessage
        return HStack(alignment: .bottom, spacing: 10) {
            FriendAvatar(stage: stage)
            Text(message)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .friendBubble()
                .id(message)
                .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 10)), removal: .opacity))
        }
        .padding(.horizontal, 2)
        .frame(minHeight: 66, alignment: .bottom)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(companion.displayName) says: \(message)")
    }

    private var homeMessage: String {
        switch pokes % 3 {
        case 1: return "I'm right here. One breath at a time."
        case 2: return "Small steps still count. Want a breather together?"
        default: break
        }
        let progress = store.progress
        guard progress.firstDay != nil else {
            return "Hi, I'm \(companion.displayName). Log when you smoke and I'll learn alongside you. No judgment."
        }
        let day = "Day \(progress.dayNumber())."
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: .now)!
        if let today = progress.cigarettesToday,
           let lastWeek = store.log(for: weekAgo),
           today < lastWeek.cigarettesSmoked {
            let weekday = weekAgo.formatted(.dateTime.weekday(.wide))
            return "\(day) Fewer cigarettes than last \(weekday). The smog over our street is thinning."
        }
        return "\(day) \(progress.stage.homeLine)"
    }

    private func todayCard(_ progress: RecoveryProgress) -> some View {
        let count = progress.cigarettesToday ?? 0
        return Button {
            router.tab = .log
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text("Today")
                    .font(.liftr(13, .medium, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(count)")
                        .font(.liftr(36, .semibold, relativeTo: .largeTitle))
                        .tracking(-1)
                        .contentTransition(.numericText(value: Double(count)))
                    Text(Product.cigarette.noun(count))
                        .font(.liftr(14, .medium, relativeTo: .subheadline))
                }
                Text(usualLine(progress))
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text("Vape \(progress.vapesToday) · Pouch \(progress.pouchesToday)")
                    .font(.liftr(12, .medium, relativeTo: .caption))
                    .foregroundStyle(Palette.inkSecondary)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .liftrCard(radius: 22)
        }
        .buttonStyle(.pressable)
        .animation(.default, value: count)
    }

    private func usualLine(_ progress: RecoveryProgress) -> String {
        if let usual = store.patterns.usualCigarettesByNow {
            return "Usually \(Int(usual.rounded())) by now"
        }
        if progress.firstDay != nil {
            return "Your usual is about \(Int(progress.baseline.rounded())) a day"
        }
        return "Tap Log when you have one"
    }

    private func scoreCard(_ progress: RecoveryProgress) -> some View {
        Button {
            router.tab = .progress
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("LIFTR Score")
                        .font(.liftr(13, .medium, relativeTo: .footnote))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Palette.inkSecondary)
                HStack(alignment: .bottom, spacing: 6) {
                    Text("\(progress.score)")
                        .font(.liftr(36, .semibold, relativeTo: .largeTitle))
                        .tracking(-1)
                        .contentTransition(.numericText(value: Double(progress.score)))
                    Spacer(minLength: 0)
                    MiniScoreGauge(score: progress.score)
                }
                Text("out of 850")
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
                Spacer(minLength: 0)
                ScoreChangePill(change: progress.scoreChangeThisWeek)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .liftrCard(radius: 22)
        }
        .buttonStyle(.pressable)
        .animation(.default, value: progress.score)
    }

    private var cravingButton: some View {
        Button {
            router.showingCravingHelp = true
        } label: {
            PrimaryButtonLabel(title: "Craving? Breathe with \(companion.displayName)", systemImage: "wind")
        }
        .buttonStyle(.pressable)
    }
}

/// "+18 this week", "−5 this week", or "Starting point" in the first week.
struct ScoreChangePill: View {
    var change: Int?

    var body: some View {
        if let change {
            if change >= 0 {
                Pill(text: "+\(change) this week")
            } else {
                Pill(text: "−\(-change) this week", foreground: Palette.warmInk, background: Palette.warm)
            }
        } else {
            Pill(text: "Starting point", foreground: Palette.inkSecondary, background: Palette.accentWash)
        }
    }
}
