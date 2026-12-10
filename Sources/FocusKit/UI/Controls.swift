import SwiftUI

// Drawn from shapes on purpose: AppKit controls are restyled by each macOS release, which is
// what made the panel look broken on 27. Nothing in here is an NSControl.

struct PanelSwitch: View {
    @Binding var on: Bool

    var body: some View {
        Capsule().fill(on ? Palette.accent : Color.primary.opacity(0.14))
            .frame(width: 34, height: 20)
            .overlay(alignment: on ? .trailing : .leading) {
                Circle().fill(.white).padding(2).shadow(color: .black.opacity(0.25), radius: 1, y: 1)
            }
            .animation(.easeOut(duration: 0.15), value: on)
    }
}

struct SwitchRow: View {
    let title: String
    var hint: String?
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                    if let hint { Text(hint).font(.caption).foregroundStyle(.secondary) }
                }
                Spacer(minLength: 8)
                PanelSwitch(on: $isOn)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isOn ? "on" : "off")
    }
}

/// Rows separated by hairlines inside one tinted container.
struct SwitchList<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.07)))
    }
}

struct PanelSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0 ... 1
    var height: CGFloat = 22
    var showsKnob = true

    var body: some View {
        GeometryReader { geo in
            let span = range.upperBound - range.lowerBound
            let frac = min(1, max(0, (value - range.lowerBound) / span))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.13)).frame(height: 4)
                Capsule().fill(Palette.accent).frame(width: max(4, geo.size.width * frac), height: 4)
                if showsKnob {
                    Circle().fill(.white).frame(width: 16, height: 16)
                        .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                        .offset(x: (geo.size.width - 16) * frac)
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let f = min(1, max(0, drag.location.x / max(geo.size.width, 1)))
                value = range.lowerBound + f * span
            })
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityValue("\(Int((value - range.lowerBound) / (range.upperBound - range.lowerBound) * 100)) percent")
        .accessibilityAdjustableAction { direction in
            let step = (range.upperBound - range.lowerBound) / 10
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }
}

struct Chip: View {
    let title: String
    var on = false
    let action: () -> Void

    var body: some View {
        Button(action: action) { Text(title).font(.callout.weight(.medium)) }
            .buttonStyle(PanelButton(shape: Capsule(), on: on))
            .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.body.weight(.semibold)).foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Palette.accent))
                .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct QuietButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.07)))
                .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct WindowCard: View {
    let title: String
    let subtitle: String
    var pid: pid_t?
    var chevron = false

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if let pid, let icon = NSRunningApplication(processIdentifier: pid)?.icon {
                    Image(nsImage: icon).resizable()
                } else {
                    Image(systemName: "macwindow").resizable().scaledToFit().padding(5)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).fontWeight(.semibold).lineLimit(1)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            if chevron { Image(systemName: "chevron.up.chevron.down").font(.caption2).foregroundStyle(.secondary) }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.07)))
    }
}
