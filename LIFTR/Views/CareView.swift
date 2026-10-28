//
//  CareView.swift
//  LIFTR
//

import SwiftUI

/// Where video visits with a clinician are booked. Both are empty until there's a real
/// booking service; until then the app says visits are coming soon.
enum LiftrCare {
    static let bookingURL: URL? = nil
    /// Shown under "Next opening", like "Today, 4:30 pm".
    static let nextOpening: String? = nil
    /// Free US quitline.
    static let quitlineURL = URL(string: "tel:+18007848669")!
}

/// LIFTR Care, opened from craving help: talk to a professional, how a visit works,
/// and other ways to get help.
struct CareView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingMessageSoon = false

    private static let steps: [(number: String, title: String, detail: String)] = [
        ("01", "A short check-in", "Five minutes of health questions."),
        ("02", "A 20-minute video visit", "With a licensed clinician."),
        ("03", "A plan that fits you", "Patches, gum or a prescription, if it's right."),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ZStack {
                    Image("LiftrLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 22)
                        .accessibilityLabel("LIFTR")
                    HStack {
                        CircleIconButton(systemImage: "chevron.left", label: "Back") { dismiss() }
                        Spacer()
                    }
                }
                .frame(height: 56)

                CareHeroCard()
                howItWorks
                otherWays

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14))
                        .padding(.top, 1)
                    Text("Not for emergencies. If you feel unwell or unsafe, call 911. To talk to someone now, call or text 988.")
                        .font(.liftr(13, relativeTo: .footnote))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Palette.inkSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(Palette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .alert("Messaging is coming soon", isPresented: $showingMessageSoon) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The LIFTR Care team isn't taking messages yet. For questions about medication, your doctor or pharmacist can help, or call 1-800-QUIT-NOW.")
        }
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("How it works")
                .font(.liftr(17, .medium, relativeTo: .headline))
                .tracking(-0.3)
                .foregroundStyle(Palette.ink)
                .padding(.bottom, 2)
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(step.number)
                        .font(.liftr(20, relativeTo: .title3))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 38, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title)
                            .font(.liftr(16, .medium, relativeTo: .body))
                            .foregroundStyle(Palette.ink)
                        Text(step.detail)
                            .font(.liftr(14, relativeTo: .subheadline))
                            .foregroundStyle(Palette.inkSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) {
                    if index < Self.steps.count - 1 { Palette.hairline.frame(height: 1) }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 2)
        .liftrCard()
        .accessibilityElement(children: .combine)
    }

    private var otherWays: some View {
        VStack(spacing: 0) {
            Button {
                showingMessageSoon = true
            } label: {
                helpRow(
                    symbol: "bubble.left",
                    title: "Message the care team",
                    detail: "Questions about your plan or medication",
                    trailing: "chevron.right"
                )
            }
            .buttonStyle(.plain)
            .overlay(alignment: .bottom) { Palette.hairline.frame(height: 1) }

            Link(destination: LiftrCare.quitlineURL) {
                helpRow(
                    symbol: "phone",
                    title: "1-800-QUIT-NOW",
                    detail: "Free quit coaching by phone in the US",
                    trailing: "arrow.up.right"
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .liftrCard()
    }

    private func helpRow(symbol: String, title: String, detail: String, trailing: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(Palette.accentDeep)
                .frame(width: 40, height: 40)
                .background(Palette.accentSoft, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.liftr(15, .medium, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                Text(detail)
                    .font(.liftr(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.inkSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: trailing)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.inkSecondary)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

/// "Talk to a professional": the dark LIFTR Care card with the glowing orb, and a way to book
/// a video visit with a licensed clinician. Used on Circle and in LIFTR Care.
struct CareHeroCard: View {
    @Environment(\.openURL) private var openURL
    @State private var showingComingSoon = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LIFTR CARE")
                .font(.liftr(11, .medium, relativeTo: .caption))
                .tracking(1.5)
                .foregroundStyle(Palette.lavender)
            Text("Talk to a professional.")
                .font(.liftr(33, .bold, relativeTo: .largeTitle))
                .tracking(-1.5)
                .foregroundStyle(.white)
                .frame(maxWidth: 220, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Text("Licensed clinicians who help people quit nicotine. Private and judgment-free.")
                .font(.liftr(15, relativeTo: .body))
                .foregroundStyle(.white.opacity(0.78))
                .lineSpacing(3)
                .frame(maxWidth: 290, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 10) {
                    bookButton
                    Spacer(minLength: 0)
                    nextOpening(alignment: .trailing)
                }
                VStack(alignment: .leading, spacing: 12) {
                    bookButton
                    nextOpening(alignment: .leading)
                }
            }
            .padding(.top, 6)
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack(alignment: .topTrailing) {
                Palette.navy
                // The blue-to-lavender orb glowing in the top corner.
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: Color(hex: 0xF4DCF8), location: 0),
                                .init(color: Color(hex: 0xD3BEF5), location: 0.12),
                                .init(color: Color(hex: 0xA4A6EF), location: 0.27),
                                .init(color: Color(hex: 0x6A86E4), location: 0.43),
                                .init(color: Color(hex: 0x3558C7), location: 0.59),
                                .init(color: Color(hex: 0x18287E), location: 0.77),
                                .init(color: Palette.navy, location: 1),
                            ],
                            center: UnitPoint(x: 0.62, y: 0.28),
                            startRadius: 0,
                            endRadius: 200
                        )
                    )
                    .frame(width: 220, height: 220)
                    .blur(radius: 5)
                    .shadow(color: Color(hex: 0x6A86E4, opacity: 0.32), radius: 40)
                    .offset(x: 78, y: -56)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .alert("Video visits are coming soon", isPresented: $showingComingSoon) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Booking with a LIFTR Care clinician isn't open yet. If you need help right now, your doctor or a quitline like 1-800-QUIT-NOW can help.")
        }
    }

    private var bookButton: some View {
        Button(action: book) {
            HStack(spacing: 8) {
                Text("Book a video visit")
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .bold))
            }
            .font(.liftr(15, .semibold, relativeTo: .headline))
            .foregroundStyle(Palette.onAccent)
            .padding(.horizontal, 20)
            .frame(height: 48)
            .background(Palette.accent, in: Capsule())
            .accentShadow()
            .fixedSize()
        }
        .buttonStyle(.pressable)
    }

    private func nextOpening(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text("Next opening")
                .font(.liftr(13, relativeTo: .footnote))
                .foregroundStyle(.white.opacity(0.74))
            Text(LiftrCare.nextOpening ?? "Coming soon")
                .font(.liftr(13, .medium, relativeTo: .footnote))
                .foregroundStyle(.white)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private func book() {
        if let url = LiftrCare.bookingURL {
            openURL(url)
        } else {
            showingComingSoon = true
        }
    }
}
