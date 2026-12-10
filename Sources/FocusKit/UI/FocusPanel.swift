import SwiftUI

struct FocusPanel: View {
    @ObservedObject var session: FocusSession
    @ObservedObject var mixer: Mixer
    @State private var blockLength: TimeInterval = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if session.running { active } else { setup }
        }
        .onChange(of: session.nudgeGrace) { _ in session.persist() }
        .onChange(of: session.minutes) { _ in session.persist() }
        .onChange(of: session.pomodoro) { _ in session.persist() }
        .onChange(of: session.wholeDisplay) { _ in session.persist() }
        .onChange(of: session.fullScreen) { _ in
            session.persist()
            session.requestFullScreenAccess()
        }
        // The ring needs the block's full length, which the session only exposes as an end time.
        .onChange(of: session.endsAt) { end in
            if let end { blockLength = max(1, end.timeIntervalSinceNow) }
        }
    }

    // MARK: before

    private var setup: some View {
        VStack(alignment: .leading, spacing: 12) {
            windowPicker

            HStack(spacing: 6) {
                ForEach([15, 25, 45, 60], id: \.self) { m in
                    Chip(title: "\(m)m", on: session.minutes == m) { session.minutes = m }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Session length")

            FlowLayout(spacing: 6) {
                Chip(title: "Keep mix", on: session.presetName == nil) { session.presetName = nil }
                ForEach(mixer.presets) { preset in
                    Chip(title: preset.name, on: session.presetName == preset.name) {
                        session.presetName = preset.name
                    }
                }
            }
            .accessibilityLabel("Sound to play")

            effects

            SwitchList {
                SwitchRow(title: "Shake when I drift", hint: "Nudges you back to the window",
                          isOn: Binding(get: { session.nudgeGrace > 0 },
                                        set: { session.nudgeGrace = $0 ? 5 : 0 }))
                if session.nudgeGrace > 0 {
                    HStack(spacing: 6) {
                        Text("After").font(.caption).foregroundStyle(.secondary)
                        ForEach([5.0, 15.0, 30.0], id: \.self) { s in
                            Chip(title: "\(Int(s))s", on: session.nudgeGrace == s) { session.nudgeGrace = s }
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 12).padding(.bottom, 8)
                }
                Divider().opacity(0.5)
                SwitchRow(title: "Clear the whole display", hint: "Not just the window",
                          isOn: $session.wholeDisplay)
                Divider().opacity(0.5)
                SwitchRow(title: "Full screen while focusing", isOn: $session.fullScreen)
                Divider().opacity(0.5)
                SwitchRow(title: "Pomodoro", hint: "Break, then another block", isOn: $session.pomodoro)
            }

            PrimaryButton(title: "Start Focus") { session.start() }
        }
    }

    private var windowPicker: some View {
        let current = session.candidate
        let label = session.candidates.first { $0.id == current?.id }?.label
            ?? current?.label ?? "No window"
        return Menu {
            if session.candidates.isEmpty { Text("No window") }
            ForEach(session.candidates) { choice in
                Button(choice.label) { session.candidate = choice.window }
            }
        } label: {
            WindowCard(title: label, subtitle: "Pinned. Everything else dims.",
                       pid: current?.pid, chevron: true)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden)
        .buttonStyle(.plain)
        .accessibilityLabel("Window to focus")
    }

    private var effects: some View {
        HStack(spacing: 10) {
            ForEach(FocusMode.allCases) { m in
                Chip(title: m.label, on: session.mode == m) {
                    session.mode = m
                    session.applyAppearance()
                }
            }
            PanelSlider(value: $session.intensity, range: 0.2 ... 0.95)
                .accessibilityLabel("Effect strength")
                .onChange(of: session.intensity) { _ in session.applyIntensity() }
        }
    }

    // MARK: during

    private var active: some View {
        VStack(alignment: .leading, spacing: 12) {
            ring.frame(maxWidth: .infinity)

            if session.lostTargets {
                Label(session.wholeDisplay ? "Focused display is gone" : "Pinned window is gone",
                      systemImage: "exclamationmark.triangle")
                    .font(.footnote).foregroundStyle(Palette.warning)
            }

            if session.fullScreenBlocked {
                Label("Full screen needs SoundBar under Privacy › Accessibility.",
                      systemImage: "exclamationmark.triangle")
                    .font(.footnote).foregroundStyle(Palette.warning)
            }

            if !session.onBreak { working }

            HStack(spacing: 8) {
                if session.onBreak {
                    QuietButton(title: "Skip break") { session.skipBreak() }
                } else {
                    QuietButton(title: "Peek 10s") { session.peek() }
                }
                // Not "Stop": the Sound tab has its own Stop, and these end different things.
                QuietButton(title: "End focus") { session.stop() }
            }
        }
    }

    private var ring: some View {
        let tint = session.onBreak ? Palette.warning : Palette.accent
        // Driven by its own clock: remainingLabel only changes once a minute.
        return TimelineView(.periodic(from: .now, by: 1)) { context in
            let left = max(0, session.endsAt?.timeIntervalSince(context.date) ?? 0)
            ZStack {
                Circle().stroke(Color.primary.opacity(0.13), lineWidth: 8)
                Circle().trim(from: 0, to: max(0.003, min(1, left / blockLength)))
                    .stroke(tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: Int(left))
                VStack(spacing: 2) {
                    Text(session.endsAt == nil ? "Focusing" : Self.clock(left))
                        .font(.system(size: 36, weight: .semibold).monospacedDigit())
                    Text(session.onBreak ? "Break · next block starts on its own"
                                         : "Block \(session.round + 1)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 160, height: 160)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private static func clock(_ seconds: TimeInterval) -> String {
        let s = Int(seconds.rounded(.up))
        let (h, m, r) = (s / 3600, s % 3600 / 60, s % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, r) : String(format: "%d:%02d", m, r)
    }

    @ViewBuilder private var working: some View {
        VStack(alignment: .leading, spacing: 10) {
            if session.wholeDisplay {
                WindowCard(title: session.focusedDisplayName ?? "Display", subtitle: "Whole display")
            } else {
                ForEach(session.targets, id: \.id) { target in
                    HStack(spacing: 6) {
                        WindowCard(title: target.label, subtitle: "Pinned", pid: target.pid)
                        if session.targets.count > 1 {
                            Button { session.drop(target.id) } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain).accessibilityLabel("Unpin \(target.label)")
                        }
                    }
                }
                Menu("Add window") {
                    ForEach(session.candidates.filter { choice in
                        !session.targets.contains { $0.id == choice.id }
                    }) { choice in
                        Button(choice.label) { session.add(choice.window) }
                    }
                }
                .menuStyle(.borderlessButton).fixedSize().font(.subheadline)
            }

            effects
        }
    }
}
