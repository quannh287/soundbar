import AppKit
import SwiftUI

/// Claude's palette (getdesign.md/claude/design-md): one warm coral accent and a single
/// amber warning. Everything else stays `Color.primary`/`.secondary` so the panel still
/// follows the system appearance behind its material.
enum Palette {
    // #cc785c went muddy brown on the dark material; dark mode lifts it to #e3917a.
    static let accent = Color(nsColor: NSColor(name: nil) { look in
        look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0.890, green: 0.569, blue: 0.478, alpha: 1)
            : NSColor(srgbRed: 0.800, green: 0.471, blue: 0.361, alpha: 1)
    })
    // Dark coral is light enough that white text on it fails contrast.
    static let onAccent = Color(nsColor: NSColor(name: nil) { look in
        look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0.12, green: 0.06, blue: 0.04, alpha: 1) : .white
    })
    static let warning = Color(.sRGB, red: 0.831, green: 0.627, blue: 0.090)  // #d4a017
}

/// Tiles and chips had drifted into two opacity scales for the same three states —
/// 0.05/0.10/0.18 against 0.08/0.16/0.30. This is the one scale.
enum Surface {
    static func fill(on: Bool, hovering: Bool = false, raised: Bool = false) -> Color {
        on ? Palette.accent.opacity(hovering ? 0.28 : 0.22)
           : Color.primary.opacity((raised ? 0.14 : 0.07) + (hovering ? 0.06 : 0))
    }

    /// A low-alpha coral fill alone reads as brown on dark; the hairline keeps "selected" coral.
    static let selectedEdge = Palette.accent.opacity(0.7)
}

extension View {
    /// Padding, shape and hit area of a pill that is not a `PanelButton` (the Auto menu).
    func chipShape(on: Bool) -> some View {
        padding(.horizontal, 12).padding(.vertical, 7)
            .background {
                Capsule().fill(Surface.fill(on: on))
                if on { Capsule().strokeBorder(Surface.selectedEdge) }
            }
            .contentShape(Capsule())
    }
}

/// The tiles and the preset chips were bare tap gestures, so the two things people click
/// most were the only two that never answered the pointer. Hover lives here, not in each
/// caller's `@State`, which is what kept the two surfaces' fills out of step.
struct PanelButton<S: InsettableShape>: ButtonStyle {
    let shape: S
    var insets = EdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)
    var on = false
    var raised = false
    var dashed = false

    func makeBody(configuration: Configuration) -> some View {
        Pill(shape: shape, insets: insets, on: on, raised: raised, dashed: dashed,
             pressed: configuration.isPressed, label: configuration.label)
    }

    private struct Pill: View {
        let shape: S
        let insets: EdgeInsets
        let on, raised, dashed: Bool
        let pressed: Bool
        let label: Configuration.Label
        @State private var hovering = false

        var body: some View {
            label
                .padding(insets)
                .background {
                    if dashed {
                        shape.strokeBorder(Color.primary.opacity(0.25),
                                           style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                    } else {
                        shape.fill(Surface.fill(on: on, hovering: hovering, raised: raised))
                        if on { shape.strokeBorder(Surface.selectedEdge) }
                    }
                }
                .contentShape(shape)
                .scaleEffect(pressed ? 0.96 : (hovering ? 1.02 : 1))
                .animation(.easeOut(duration: 0.12), value: pressed)
                .animation(.easeOut(duration: 0.12), value: hovering)
                .onHover { hovering = $0 }
        }
    }
}
