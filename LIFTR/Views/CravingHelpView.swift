//
//  CravingHelpView.swift
//  LIFTR
//

import SwiftData
import SwiftUI

/// Craving help: one minute of breathing with your friend, a voice note from someone who cares,
/// a quick talk with your friend, or a professional.
struct CravingHelpView: View {
    enum Phase {
        case idle, breatheIn, hold, breatheOut, done
    }

    @Environment(CheckInStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(Companion.self) private var companion
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Encouragement.createdAt, order: .reverse) private var encouragements: [Encouragement]

    @State private var phase = Phase.idle
    @State private var breathing: Task<Void, Never>?
    @State private var ringScale = 0.86
    @State private var glow = 0.0
    @State private var player = VoiceNotePlayer()
    @State private var loggedCraving = false

    private var isRunning: Bool { breathing != nil }

    var body: some View {
        let stage = max(store.progress.stage, .cuttingDown)
        ScrollView {
            VStack(spacing: 12) {
                header
                VStack(spacing: 6) {
                    Text("You're okay.\nLet's ride this one out.")
                        .font(.liftr(26, .semibold, relativeTo: .title))
                        .tracking(-0.9)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Palette.ink)
                    Text("Cravings usually pass in a few minutes.")
                        .font(.liftr(15, relativeTo: .body))
                        .foregroundStyle(Palette.inkBody)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                breathingCircle(stage: stage)
                VStack(spacing: 6) {
                    startButton
                    Text("In for 4 · hold for 1 · out for 5")
                        .font(.liftr(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.inkSecondary)
                }
                otherHelp(stage: stage)
                    .padding(.top, 4)
                NavigationLink {
                    CareView()
                } label: {
                    Label("Need more support? Talk to a professional", systemImage: "cross.case")
                        .font(.liftr(14, .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Palette.accentDeep)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.pressable)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(alignment: .top) { cityBackdrop(stage: stage) }
        .toolbar(.hidden, for: .navigationBar)
        .onDisappear {
            breathing?.cancel()
            player.stop()
        }
    }

    private var header: some View {
        ZStack {
            Text("Craving help")
                .font(.liftr(14, .semibold, relativeTo: .headline))
                .foregroundStyle(Palette.accentInk)
                .padding(.horizontal, 14)
                .frame(height: 30)
                .background(Color.white.opacity(0.88), in: Capsule())
            HStack {
                CircleIconButton(systemImage: "xmark", label: "Close", fill: Color.white.opacity(0.9)) { dismiss() }
                Spacer()
            }
        }
        .frame(height: 44)
        .padding(.top, 6)
    }

    private func label(for phase: Phase) -> String {
        switch phase {
        case .idle: "Breathe with \(companion.displayName)"
        case .breatheIn: "Breathe in…"
        case .hold: "Hold"
        case .breatheOut: "And out, slowly…"
        case .done: "Nice. That was one minute."
        }
    }

    private func breathingCircle(stage: FriendStage) -> some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                Circle()
                    .fill(RadialGradient(colors: [.white.opacity(0.95), .white.opacity(0)], center: .center, startRadius: 0, endRadius: 83))
                    .frame(width: 236, height: 236)
                    .scaleEffect(0.7 + 0.4 * glow)
                    .opacity(0.75 * glow)
                Circle()
                    .fill(Color.white.opacity(0.55))
                    .overlay(Circle().strokeBorder(Palette.accentRing, lineWidth: 1.5))
                    .frame(width: 224, height: 224)
                    .scaleEffect(ringScale)
                    .padding(.top, 6)
                FriendView(stage: stage, mode: isRunning ? .breathe : .idle)
                    .frame(width: 128, height: 200)
                    .padding(.top, 20)
            }
            .frame(height: 232)

            Text(label(for: phase))
                .font(.liftr(21, .semibold, relativeTo: .title2))
                .foregroundStyle(Palette.accentInk)
                .frame(height: 30)
                .id(phase)
                .transition(.opacity)
                .accessibilityAddTraits(.updatesFrequently)
        }
        .animation(.easeInOut(duration: 0.4), value: phase)
    }

    private var startButton: some View {
        Button {
            if isRunning { stopBreathing() } else { startBreathing() }
        } label: {
            Label(isRunning ? "Pause" : (phase == .done ? "Again · 1 minute" : "Start · 1 minute"),
                  systemImage: isRunning ? "pause.fill" : "play.fill")
                .font(.liftr(16, .semibold, relativeTo: .headline))
                .foregroundStyle(isRunning ? Palette.accentDeep : Palette.onAccent)
                .padding(.horizontal, 28)
                .frame(height: 52)
                .background(isRunning ? Color.white : Palette.accent, in: Capsule())
                .overlay {
                    if isRunning { Capsule().strokeBorder(Palette.accentRing, lineWidth: 1.5) }
                }
                .accentShadow(!isRunning)
        }
        .buttonStyle(.pressable)
    }

    private func startBreathing() {
        noteCraving()
        player.stop()
        breathing = Task { @MainActor in
            for _ in 0..<6 {
                phase = .breatheIn
                withAnimation(.easeInOut(duration: 4)) { ringScale = 1; glow = 1 }
                guard await pause(4) else { return }
                phase = .hold
                guard await pause(1) else { return }
                phase = .breatheOut
                withAnimation(.easeInOut(duration: 5)) { ringScale = 0.72; glow = 0 }
                guard await pause(5) else { return }
            }
            phase = .done
            withAnimation(.easeInOut(duration: 1.2)) { ringScale = 0.86 }
            breathing = nil
        }
    }

    private func stopBreathing() {
        breathing?.cancel()
        breathing = nil
        phase = .idle
        withAnimation(.easeInOut(duration: 1.2)) { ringScale = 0.86; glow = 0 }
    }

    /// Waits, returning false if the exercise was stopped meanwhile.
    private func pause(_ seconds: Double) async -> Bool {
        try? await Task.sleep(for: .seconds(seconds))
        return !Task.isCancelled
    }

    /// Counts this as a craving once, the first time the user does something here.
    private func noteCraving() {
        guard !loggedCraving else { return }
        loggedCraving = true
        store.logCraving()
    }

    // MARK: - Other things that help

    private func otherHelp(stage: FriendStage) -> some View {
        VStack(spacing: 0) {
            if let note = encouragements.first(where: { $0.kind == .voice }) {
                voiceNoteRow(note)
                Divider().overlay(Palette.divider)
            } else if let photo = encouragements.first(where: { $0.kind == .photo }) {
                photoRow(photo)
                Divider().overlay(Palette.divider)
            } else {
                circleInviteRow
                Divider().overlay(Palette.divider)
            }
            talkRow(stage: stage)
        }
        .liftrCard()
    }

    private func voiceNoteRow(_ note: Encouragement) -> some View {
        let name = note.member?.name ?? "Someone"
        let isPlaying = player.isPlaying(note.fileURL)
        return HStack(spacing: 12) {
            InitialAvatar(name: name, color: note.member?.avatarColor ?? Palette.familyAvatar, size: 44)
            VStack(alignment: .leading, spacing: 5) {
                Text("\(name) left you a voice note")
                    .font(.liftr(14, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                HStack(spacing: 8) {
                    WaveformBars(count: 28, progress: isPlaying ? player.progress : 0)
                    Text((note.duration ?? 0).minutesAndSeconds)
                        .font(.liftr(13, .medium, relativeTo: .footnote))
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            Spacer(minLength: 0)
            PlayButton(isPlaying: isPlaying) {
                noteCraving()
                stopBreathing()
                player.toggle(note.fileURL)
            }
            .accessibilityLabel(isPlaying ? "Pause voice note from \(name)" : "Play voice note from \(name)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func photoRow(_ photo: Encouragement) -> some View {
        HStack(spacing: 12) {
            EncouragementPhoto(item: photo, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("\(photo.member?.name ?? "Someone") sent you a photo")
                    .font(.liftr(14, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                if let caption = photo.caption {
                    Text("“\(caption)”")
                        .font(.bubble(14))
                        .foregroundStyle(Palette.inkBody)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var circleInviteRow: some View {
        Button {
            dismiss()
            router.tab = .circle
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "person.2")
                    .font(.system(size: 18))
                    .foregroundStyle(Palette.accentDeep)
                    .frame(width: 44, height: 44)
                    .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Hear from your circle")
                        .font(.liftr(16, .semibold, relativeTo: .headline))
                    Text("Save a voice note from someone who cares")
                        .font(.liftr(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.inkSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.inkSecondary)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func talkRow(stage: FriendStage) -> some View {
        HStack(spacing: 12) {
            FriendAvatar(stage: stage)
            VStack(alignment: .leading, spacing: 1) {
                Text("Talk to \(companion.displayName)")
                    .font(.liftr(16, .semibold, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                Text(CoachView.allowsTyping ? "Say it out loud, or type it" : "Say it out loud")
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
            }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                roundButton("mic", label: "Talk to \(companion.displayName) by voice") {
                    noteCraving()
                    router.openCoach(voice: true)
                }
                if CoachView.allowsTyping {
                    roundButton("bubble.left", label: "Chat with \(companion.displayName)") {
                        noteCraving()
                        router.openCoach(voice: false)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func roundButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Palette.accentDeep)
                .frame(width: 44, height: 44)
                .background(Palette.accentSoft, in: Circle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
    }

    /// The friend's street behind the top of the screen, fading into the page.
    private func cityBackdrop(stage: FriendStage) -> some View {
        CityView(stage: stage, framing: .craving)
            .frame(height: 500)
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Palette.background.opacity(0.25), location: 0),
                        .init(color: Palette.background.opacity(0), location: 0.22),
                        .init(color: Palette.background.opacity(0), location: 0.52),
                        .init(color: Palette.background.opacity(0.92), location: 0.86),
                        .init(color: Palette.background, location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Palette.background)
            .ignoresSafeArea()
    }
}

/// Round purple play / pause button.
struct PlayButton: View {
    var isPlaying: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 16))
                .foregroundStyle(Palette.onAccent)
                .frame(width: 44, height: 44)
                .background(Palette.accent, in: Circle())
        }
        .buttonStyle(.pressable)
    }
}

/// A circle with someone's first initial.
struct InitialAvatar: View {
    var name: String
    var color: Color
    var size: CGFloat = 44

    var body: some View {
        Text(name.first.map { String($0).uppercased() } ?? "?")
            .font(.liftr(size * 0.38, .semibold, relativeTo: .headline))
            .foregroundStyle(Palette.warmInk)
            .frame(width: size, height: size)
            .background(color, in: Circle())
            .accessibilityHidden(true)
    }
}
