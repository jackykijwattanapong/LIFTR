//
//  CoachView.swift
//  LIFTR
//

import SwiftUI

/// Coach: talk out loud with the ElevenLabs voice partner (or type, when that's switched on).
/// Learns only from your logs. Voice calls are folded into the thread when they end.
struct CoachView: View {
    enum Mode { case text, voice }

    /// Typing is switched off for now, so Coach is voice only. Set to true to bring the Text tab back.
    static let allowsTyping = false

    @Environment(CheckInStore.self) private var store
    @Environment(CheckInPartner.self) private var partner
    @Environment(Reminders.self) private var reminders
    @Environment(AppRouter.self) private var router
    @Environment(Companion.self) private var companion

    @State private var thread = CoachThread()
    @State private var mode = CoachView.allowsTyping ? Mode.text : Mode.voice
    @State private var draft = ""
    /// Lines from the current or last voice call that aren't in the thread yet.
    @State private var showsCallLines = false
    /// Friend replies that have finished appearing, so they don't type out again.
    @State private var revealedFriendIDs: Set<String> = []
    /// Set when a voice call ends, to show where the day stands.
    @State private var showsDayCard = false
    @FocusState private var isTyping: Bool

    /// Bumped when a backend address is saved in the app, so the view re-checks the settings.
    @State private var settingsRevision = 0

    private var backend: BackendSettings? {
        _ = settingsRevision
        return BackendSettings.load()
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Palette.cardBorder.frame(height: 1)
            conversation
        }
        .background(Palette.background)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                if mode == .voice, !partner.isConfigured {
                    AgentSetupCard()
                }
                if mode == .text, backend == nil {
                    BackendSetupCard {
                        settingsRevision += 1
                        store.syncPending()
                    }
                }
                if mode == .text { textInput } else { voiceButton }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, isTyping ? 8 : LiftrTabBar.clearance + 2)
            .background(Palette.background)
        }
        .onAppear {
            thread.start(patterns: store.patterns, reminders: reminders, name: companion.displayName)
            handleRouterRequests()
        }
        .onChange(of: router.coachStartsVoice) { handleRouterRequests() }
        .onChange(of: router.coachPrefersText) { handleRouterRequests() }
        .onChange(of: partner.status) {
            // Fold a finished call into the thread so typing afterwards keeps the order.
            if !partner.status.isLive, case .ended = partner.status {
                foldCallIntoThread()
                store.refresh()
                showsDayCard = true
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        let stage = max(store.progress.stage, .cuttingDown)
        let isActive = partner.status == .speaking || partner.status == .listening
        return HStack(spacing: 12) {
            ZStack {
                if isActive {
                    PulseRings(color: partner.status == .speaking ? Palette.accentRing : Palette.accentLine, size: 48)
                        .frame(width: 48, height: 48)
                }
                FriendAvatar(stage: stage, size: 48)
            }
            .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("Coach \(companion.displayName)")
                    .font(.liftr(18, .semibold, relativeTo: .headline))
                    .tracking(-0.4)
                    .foregroundStyle(Palette.ink)
                Text(statusLine)
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
                    .contentTransition(.opacity)
            }
            Spacer(minLength: 0)
            if Self.allowsTyping {
                HStack(spacing: 0) {
                    segment("Text", isOn: mode == .text) { switchMode(.text) }
                    segment("Voice", isOn: mode == .voice) { switchMode(.voice) }
                }
                .padding(3)
                .background(Palette.segment, in: Capsule())
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Type or talk")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .padding(.top, 4)
        .padding(.bottom, 6)
        .animation(.easeOut(duration: 0.2), value: isActive)
    }

    private var statusLine: String {
        switch partner.status {
        case .connecting: "Connecting…"
        case .listening: "Listening…"
        case .thinking: "Thinking…"
        case .speaking: "Talking…"
        case .idle, .ended, .failed: "Learns only from your logs"
        }
    }

    private func segment(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.liftr(13, .semibold, relativeTo: .footnote))
                .foregroundStyle(isOn ? Palette.ink : Palette.inkSecondary)
                .padding(.horizontal, 14)
                .frame(height: 38)
                .background {
                    if isOn {
                        Capsule().fill(Palette.card).shadow(color: Palette.ink.opacity(0.16), radius: 1.5, y: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func switchMode(_ newMode: Mode) {
        guard newMode != mode else { return }
        withAnimation(.easeOut(duration: 0.2)) { mode = newMode }
        if newMode == .text, partner.status.isLive {
            Task { await partner.end() }
        }
        if newMode == .voice { isTyping = false }
    }

    private func handleRouterRequests() {
        if router.coachStartsVoice {
            router.coachStartsVoice = false
            switchMode(.voice)
            if partner.isConfigured, !partner.status.isLive { startCall() }
        }
        if router.coachPrefersText {
            router.coachPrefersText = false
            if Self.allowsTyping {
                switchMode(.text)
                isTyping = true
            }
        }
    }

    // MARK: - Conversation

    private var callItems: [CoachThread.Item] {
        guard showsCallLines else { return [] }
        var items = partner.lines.map { line in
            CoachThread.Item(id: "call-\(line.id)", kind: line.fromUser ? .voice(line.text) : .friend(line.text, nil))
        }
        if let logged = partner.lastLogged {
            items.append(CoachThread.Item(id: "call-logged", kind: .note("✓ \(logged)")))
        }
        if case let .failed(message) = partner.status {
            items.append(CoachThread.Item(id: "call-failed", kind: .note(message)))
        }
        return items
    }

    private var allItems: [CoachThread.Item] { thread.items + callItems }

    /// The newest thing the friend said, which fades in a word at a time.
    private var latestFriendID: String? { allItems.last(where: \.isFromFriend)?.id }

    private var friendIsComposing: Bool {
        thread.isTyping || partner.status == .thinking
    }

    private var conversation: some View {
        let stage = max(store.progress.stage, .cuttingDown)
        let items = allItems
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(items) { item in
                        row(item, stage: stage)
                            .id(item.id)
                            .transition(.opacity.combined(with: .offset(y: 8)))
                    }

                    if friendIsComposing {
                        HStack(alignment: .bottom, spacing: 8) {
                            FriendAvatar(stage: stage, size: 30)
                            TypingDots()
                                .padding(.horizontal, 16)
                                .frame(height: 40)
                                .background(Color.white, in: BubbleShape(radius: 20))
                                .overlay(BubbleShape(radius: 20).stroke(Palette.hairline, lineWidth: 1))
                            Spacer(minLength: 0)
                        }
                        .transition(.opacity)
                    }

                    if !thread.suggestions.isEmpty, !thread.isTyping {
                        FlowLayout(spacing: 6) { suggestionChips }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.leading, 38)
                            .transition(.opacity)
                    }

                    if showsDayCard {
                        DayCard()
                            .padding(.top, 6)
                            .transition(.opacity.combined(with: .offset(y: 10)))
                    }

                    if let syncError = store.syncError {
                        Label("Check-ins aren't syncing: \(syncError)", systemImage: "exclamationmark.icloud")
                            .font(.liftr(13, .medium, relativeTo: .footnote))
                            .foregroundStyle(Palette.warmInk)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)
                    }
                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .animation(.easeOut(duration: 0.3), value: items)
                .animation(.easeOut(duration: 0.3), value: friendIsComposing)
                .animation(.easeOut(duration: 0.3), value: thread.suggestions)
                .animation(.spring(duration: 0.45), value: showsDayCard)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .defaultScrollAnchor(.bottom)
            .onChange(of: items) { scrollToBottom(proxy) }
            .onChange(of: friendIsComposing) { scrollToBottom(proxy) }
            .onChange(of: isTyping) { scrollToBottom(proxy) }
            .onChange(of: showsDayCard) { scrollToBottom(proxy) }
        }
    }

    @ViewBuilder
    private func row(_ item: CoachThread.Item, stage: FriendStage) -> some View {
        switch item.kind {
        case let .separator(text):
            Text(text)
                .font(.liftr(12, .medium, relativeTo: .caption))
                .foregroundStyle(Palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
        case let .friend(text, attachment):
            HStack(alignment: .bottom, spacing: 8) {
                FriendAvatar(stage: stage, size: 30)
                VStack(alignment: .leading, spacing: 8) {
                    WordByWord(text: text, animates: item.id == latestFriendID && !revealedFriendIDs.contains(item.id)) {
                        revealedFriendIDs.insert(item.id)
                    }
                    .font(.bubble())
                    .lineSpacing(3)
                    if let attachment {
                        AttachmentView(attachment: attachment) { router.showingCravingHelp = true }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 11)
                .background(Color.white, in: BubbleShape(radius: 20))
                .overlay(BubbleShape(radius: 20).stroke(Palette.hairline, lineWidth: 1))
                .frame(maxWidth: 290, alignment: .leading)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        case let .me(text):
            HStack {
                Spacer(minLength: 60)
                Text(text)
                    .font(.liftr(15, relativeTo: .body))
                    .foregroundStyle(Palette.onAccent)
                    .lineSpacing(2)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Palette.accent, in: MyBubbleShape())
                    .accessibilityLabel("You: \(text)")
            }
        case let .voice(text):
            HStack {
                Spacer(minLength: 80)
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 9) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11))
                            .frame(width: 30, height: 30)
                            .background(Color.white.opacity(0.22), in: Circle())
                        WaveformBars(count: 24, idle: Color.white.opacity(0.75), played: .white)
                    }
                    Text("“\(text)”")
                        .font(.liftr(14, relativeTo: .subheadline))
                        .italic()
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Palette.onAccent)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Palette.accent, in: MyBubbleShape())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("You said: \(text)")
            }
        case let .note(text):
            Text(text)
                .font(.liftr(13, .medium, relativeTo: .footnote))
                .foregroundStyle(Palette.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.3)) { proxy.scrollTo("bottom", anchor: .bottom) }
    }

    private var suggestionChips: some View {
        ForEach(thread.suggestions, id: \.self) { suggestion in
            Button(suggestion.rawValue) { pick(suggestion) }
                .font(.liftr(14, .semibold, relativeTo: .subheadline))
                .foregroundStyle(Palette.accentDeep)
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(Palette.card, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.accent, lineWidth: 1.5))
                .buttonStyle(.pressable)
        }
    }

    // MARK: - Typing

    private var textInput: some View {
        HStack(spacing: 8) {
            TextField("Message \(companion.displayName)…", text: $draft)
                .font(.liftr(15, relativeTo: .body))
                .foregroundStyle(Palette.ink)
                .focused($isTyping)
                .submitLabel(.send)
                .onSubmit(send)
                .padding(.horizontal, 18)
                .frame(height: 52)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Color(hex: 0x0A0E24, opacity: 0.14), lineWidth: 1))
            Button(action: send) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: 52, height: 52)
                    .background(Palette.accent, in: Circle())
            }
            .buttonStyle(.pressable)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || thread.isTyping)
            .accessibilityLabel("Send")
        }
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !thread.isTyping else { return }
        draft = ""
        foldCallIntoThread()
        thread.clearSuggestions()
        thread.append(.me(text))

        guard let backend else {
            thread.append(.note("Typed replies need the LIFTR backend. Enter its address below, or switch to Voice."))
            return
        }
        let history = thread.chatHistory
        let progress = store.progress
        Task {
            thread.setTyping(true)
            do {
                let reply = try await BackendClient(settings: backend).coachReply(messages: history, progress: progress)
                thread.setTyping(false)
                thread.append(.friend(reply, nil))
            } catch {
                thread.setTyping(false)
                thread.append(.note("Couldn't reach the coach: \(error.localizedDescription)"))
            }
        }
    }

    private func pick(_ suggestion: CoachThread.Suggestion) {
        thread.clearSuggestions()
        switch suggestion {
        case .planIt:
            thread.append(.me("Yes, plan it."))
            let window = thread.offeredWindow ?? .afternoon
            Task {
                await reminders.setBreather(true, window: window)
                if reminders.breatherEnabled {
                    let time = Reminders.timeText(window.breatherTime)
                    await thread.reply(.friend("Done. Weekdays at \(time) I'll check in. A 3-minute walk, or tea with me. You pick.", .plan("Weekdays · \(time)")))
                } else {
                    await thread.reply(.friend("I can't send check-ins while notifications are off. You can allow them in Settings, then try again from the bell on Home.", nil))
                }
            }
        case .otherIdeas:
            thread.append(.me("What else could I try?"))
            Task { await thread.reply(.friend("Step outside. Cold water. A quick text to someone you like. Or one minute of breathing with me.", .breathe)) }
        case .notToday:
            thread.append(.me("Not today."))
            Task { await thread.reply(.friend("That's okay. I'm here whenever you want to talk.", nil)) }
        }
    }

    // MARK: - Voice

    private var voiceButton: some View {
        let isLive = partner.status.isLive
        return HStack(spacing: 10) {
            if isLive {
                Button {
                    Task { await partner.toggleMute() }
                } label: {
                    Image(systemName: partner.isMuted ? "mic.slash.fill" : "mic.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(Palette.accentDeep)
                        .frame(width: 52, height: 52)
                        .background(Palette.accentSoft, in: Circle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(partner.isMuted ? "Unmute" : "Mute")
            }
            ZStack {
                if partner.status == .listening {
                    PulseRings(color: Palette.accentRing, size: 52, cornerRadius: 26)
                }
                Button {
                    if isLive { Task { await partner.end() } } else { startCall() }
                } label: {
                    Label(voiceLabel, systemImage: isLive ? "phone.down.fill" : "mic")
                        .font(.liftr(15, .semibold, relativeTo: .headline))
                        .foregroundStyle(Palette.onAccent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Palette.accent, in: Capsule())
                        .accentShadow(!isLive)
                }
                .buttonStyle(.pressable)
                .disabled(!partner.isConfigured)
                .opacity(partner.isConfigured ? 1 : 0.5)
            }
            .frame(height: 52)
        }
        .animation(.easeOut(duration: 0.2), value: isLive)
    }

    private var voiceLabel: String {
        let name = companion.displayName
        switch partner.status {
        case .connecting: return "Connecting… tap to end"
        case .listening: return "Listening… tap to end"
        case .thinking: return "\(name) is thinking…"
        case .speaking: return "\(name) is talking…"
        case .idle, .ended, .failed: return "Tap to talk to \(name)"
        }
    }

    private func startCall() {
        foldCallIntoThread()
        thread.clearSuggestions()
        showsDayCard = false
        showsCallLines = true
        Task { await partner.start() }
    }

    /// Moves the last call's transcript into the thread. A new call clears `partner.lines`.
    private func foldCallIntoThread() {
        guard showsCallLines, !partner.status.isLive else { return }
        thread.append(callItems)
        showsCallLines = false
    }
}

// MARK: - Lines

/// Fades text in a word at a time. Hidden words still take up their space,
/// so the lines don't reflow as it fills in.
private struct WordByWord: View {
    var text: String
    var animates = true
    var color = Palette.ink
    var onFinished: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When each word starts to fade in.
    @State private var starts: [Date] = []
    @State private var isDone = false

    /// Time between one word starting to appear and the next.
    private static let delay = 0.08
    /// How long each word takes to fade in.
    private static let fade = 0.35

    var body: some View {
        Group {
            if reduceMotion || !animates {
                Text(text).foregroundColor(color)
            } else {
                TimelineView(.animation(paused: isDone)) { context in
                    words(at: context.date)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(text)
        .task(id: text) { await reveal() }
    }

    private func words(at now: Date) -> Text {
        var result = Text("")
        var start = text.startIndex
        for (index, end) in Self.wordEnds(in: text).enumerated() {
            let opacity = index < starts.count ? min(max(now.timeIntervalSince(starts[index]) / Self.fade, 0), 1) : 0
            result = result + Text(text[start..<end]).foregroundColor(color.opacity(opacity))
            start = end
        }
        return result
    }

    private func reveal() async {
        guard animates, !reduceMotion else { return }
        let count = Self.wordEnds(in: text).count
        // The text can grow while it streams in; new words queue up behind the ones already showing.
        var next = max(starts.last.map { $0.addingTimeInterval(Self.delay) } ?? .now, .now)
        while starts.count < count {
            starts.append(next)
            next = next.addingTimeInterval(Self.delay)
        }
        if starts.count > count { starts.removeLast(starts.count - count) }
        isDone = false
        guard let last = starts.last else { return }
        try? await Task.sleep(for: .seconds(max(last.timeIntervalSinceNow + Self.fade, 0)))
        guard !Task.isCancelled else { return }
        isDone = true
        onFinished()
    }

    /// Where each word ends, counting the space after it.
    private static func wordEnds(in text: String) -> [String.Index] {
        var ends: [String.Index] = []
        var start = text.startIndex
        while let word = text.range(of: #"\S+\s*"#, options: .regularExpression, range: start..<text.endIndex) {
            ends.append(word.upperBound)
            start = word.upperBound
        }
        return ends
    }
}

/// Where today stands, shown after a voice call ends. Styled like the card on Log.
private struct DayCard: View {
    @Environment(CheckInStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(Companion.self) private var companion

    var body: some View {
        let progress = store.progress
        let stage = max(progress.stage, .cuttingDown)
        let today = store.log(for: .now)
        let counts: [(Product, Int)] = [
            (.cigarette, progress.cigarettesToday ?? 0),
            (.vape, progress.vapesToday),
            (.pouch, progress.pouchesToday),
        ]
        let logged = counts.filter { $0.1 > 0 }.map { "\($0.1) \($0.0.noun($0.1))" }

        let title: String
        let line: String
        if !logged.isEmpty {
            title = "Today · \(logged.joined(separator: " · "))"
            line = "That's today so far. Thanks for being honest with me."
        } else if progress.loggedToday {
            title = "Today · No nicotine"
            line = "Nothing today. I'm proud of you."
        } else {
            title = "Today · Nothing logged yet"
            line = "Tell me later how the rest of the day goes."
        }

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CityView(stage: stage, framing: .thumbnail)
                    .frame(width: 96, height: 96)
                    .overlay(alignment: .bottom) {
                        FriendView(stage: stage, mode: .still)
                            .frame(width: 53, height: 82)
                            .padding(.bottom, 4)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.liftr(17, .semibold, relativeTo: .headline))
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(line)
                        .font(.liftr(15, relativeTo: .body))
                        .foregroundStyle(Palette.inkBody)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            let details = [
                today?.cravingLevel.map { "Craving \($0)/10" },
                today?.mood.map { "Feeling \($0.lowercased())" },
                logged.isEmpty && progress.currentStreak > 0 ? "\(progress.currentStreak)-day streak" : nil,
            ].compactMap { $0 }
            if !details.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(details, id: \.self) { Pill(text: $0) }
                }
            }

            HStack(spacing: 10) {
                LeafNote(text: logged.isEmpty
                    ? "Each log helps \(companion.displayName) learn."
                    : "A slip moves \(companion.displayName) back one step at most. Never to the start.")
                Spacer(minLength: 0)
                Button("Edit in Log") { router.tab = .log }
                    .font(.liftr(14, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Palette.accentDeep)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
            }
            .padding(.top, 10)
            .overlay(alignment: .top) {
                Line().stroke(Palette.dashed, style: StrokeStyle(lineWidth: 1, dash: [4, 3])).frame(height: 1)
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 16)
        .padding(.vertical, 14)
        .liftrCard(radius: 26)
        .accessibilityElement(children: .contain)
    }
}

private struct AttachmentView: View {
    var attachment: CoachThread.Attachment
    var onBreathe: () -> Void

    @Environment(Companion.self) private var companion

    var body: some View {
        switch attachment {
        case let .insight(insight):
            InsightCard(insight: insight)
        case let .plan(time):
            HStack(spacing: 10) {
                Image(systemName: "timer")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Palette.accent)
                    .frame(width: 36, height: 36)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 0) {
                    Text(time)
                        .font(.liftr(14, .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Palette.accentInk)
                    Text("Breather with \(companion.displayName)")
                        .font(.liftr(12, relativeTo: .caption))
                        .foregroundStyle(Palette.accentDeep)
                }
                Spacer(minLength: 0)
                Text("On")
                    .font(.liftr(12, .semibold, relativeTo: .caption))
                    .foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Palette.accent, in: Capsule())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        case .breathe:
            Button(action: onBreathe) {
                HStack(spacing: 7) {
                    Text("Breathe with \(companion.displayName)")
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                }
                .font(.liftr(14, .semibold, relativeTo: .subheadline))
                .foregroundStyle(Palette.accentDeep)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .background(Palette.accentSoft, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.accentLine, lineWidth: 1))
            }
            .buttonStyle(.pressable)
        }
    }
}

/// "Toughest window: 2–4 pm" with a bar per part of the day.
private struct InsightCard: View {
    var insight: CoachThread.Insight

    var body: some View {
        let peak = max(insight.counts.values.max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Toughest window")
                    .font(.liftr(12, .semibold, relativeTo: .caption))
                Spacer()
                Text("This week")
                    .font(.liftr(12, .medium, relativeTo: .caption))
            }
            .foregroundStyle(Palette.inkSecondary)
            Text(insight.window.label)
                .font(.liftr(24, .semibold, relativeTo: .title2))
                .tracking(-0.7)
                .foregroundStyle(Palette.ink)
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(UsagePatterns.Window.allCases) { window in
                    let count = insight.counts[window] ?? 0
                    VStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(window == insight.window ? Palette.accent : Color(hex: 0xDCD7EE))
                            .frame(height: 5 + 22 * CGFloat(count) / CGFloat(peak))
                        Text(window.shortLabel)
                            .font(.liftr(9, .semibold, relativeTo: .caption2))
                            .foregroundStyle(Palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
            .frame(height: 42, alignment: .bottom)
            .accessibilityHidden(true)
            Text("\(insight.inWindow) of \(insight.total) this week\(insight.pattern.map { " · \($0)" } ?? "")")
                .font(.liftr(13, relativeTo: .footnote))
                .foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Palette.accentWash, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Three bouncing dots while the friend is working on a reply.
private struct TypingDots: View {
    @Environment(Companion.self) private var companion
    @State private var bounce = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color(hex: 0x7C74A8))
                    .frame(width: 7, height: 7)
                    .offset(y: bounce ? -3 : 0)
                    .opacity(bounce ? 1 : 0.45)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(index) * 0.15), value: bounce)
            }
        }
        .frame(height: 28)
        .onAppear { bounce = true }
        .accessibilityLabel("\(companion.displayName) is typing")
    }
}

/// Shown in text mode until the app knows where the LIFTR backend runs.
private struct BackendSetupCard: View {
    var onSave: () -> Void
    @State private var address = "http://localhost:8080"
    @State private var invalid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Typed coaching isn't connected yet")
                .font(.liftr(15, .semibold, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
            Text("Start the backend (see backend/README.md) and enter its address. In the simulator on the same Mac, that's http://localhost:8080. You can also add it to LIFTR/Backend.plist.")
                .font(.liftr(13, relativeTo: .footnote))
                .foregroundStyle(Palette.inkSecondary)
            HStack {
                TextField("https://…", text: $address)
                    .font(.liftr(15, relativeTo: .body))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .onSubmit(save)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Palette.chipBorder, lineWidth: 1))
                Button("Save", action: save)
                    .font(.liftr(15, .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(Palette.accent, in: Capsule())
                    .disabled(address.isEmpty)
            }
            if invalid {
                Text("That doesn't look like a web address. It starts with http:// or https://.")
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.warmInk)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liftrCard(radius: 20, fill: Palette.accentWash)
    }

    private func save() {
        guard let url = BackendSettings.normalizedURL(address) else {
            invalid = true
            return
        }
        invalid = false
        UserDefaults.standard.set(url.absoluteString, forKey: BackendSettings.savedURLKey)
        onSave()
    }
}

/// Shown in voice mode until the ElevenLabs agent is set up.
struct AgentSetupCard: View {
    @Environment(CheckInPartner.self) private var partner
    @Environment(Companion.self) private var companion
    @State private var agentID = ""
    @State private var invalid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(companion.displayName)'s voice isn't set up yet")
                .font(.liftr(15, .semibold, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
            Text("Paste your ElevenLabs agent ID below, or add it to LIFTR/ElevenLabs.plist. See docs/elevenlabs-agent.md.")
                .font(.liftr(13, relativeTo: .footnote))
                .foregroundStyle(Palette.inkSecondary)
            HStack {
                TextField("agent_…", text: $agentID)
                    .font(.liftr(15, relativeTo: .body))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit(save)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Palette.chipBorder, lineWidth: 1))
                Button("Save", action: save)
                    .font(.liftr(15, .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(Palette.accent, in: Capsule())
                    .disabled(agentID.isEmpty)
            }
            if invalid {
                Text("That doesn't look like an agent ID. It starts with agent_.")
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.warmInk)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liftrCard(radius: 20, fill: Palette.accentWash)
    }

    private func save() {
        invalid = !partner.saveAgentID(agentID)
    }
}
