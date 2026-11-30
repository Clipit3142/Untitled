#if canImport(SwiftUI)
import SwiftUI

/// Transient notices from the engine, shown at the bottom of a window or panel. `usesGlass`
/// must be false inside an already-glass surface (the menu bar panel) — glass can't sample
/// other glass (3.16) — and true floating over a plain window's content (main window,
/// onboarding), where it's genuine floating chrome rather than content.
struct NoticeStack: View {
    @Environment(AppModel.self) private var model
    var usesGlass: Bool = false

    var body: some View {
        // Only wrapped in a GlassEffectContainer when actually using glass: an empty container
        // is harmless on its own, but this view can also sit inside an already-glass surface
        // (the menu bar panel's NSGlassEffectView), where nesting a container here regardless
        // of whether anything inside it is glass still counts as stacking glass on glass (3.16)
        // and broke that host's whole SwiftUI layout rather than just this view's.
        if usesGlass {
            GlassEffectContainer { stack }
        } else {
            stack
        }
    }

    private var stack: some View {
        VStack(spacing: Spacing.xs) {
            ForEach(model.notices) { notice in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                    Image(systemName: "info.circle")
                    Text(verbatim: notice.text).appText(.secondary).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button("Dismiss", systemImage: "xmark") { model.dismiss(notice) }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                }
                .padding(Spacing.s)
                .modifier(NoticeBackground(usesGlass: usesGlass))
                .accessibilityElement(children: .contain)
                .task {
                    try? await Task.sleep(for: .seconds(8))
                    model.dismiss(notice)
                }
            }
        }
    }
}

/// A ViewModifier gate rather than a `.if` helper wrapping `glassEffect` (that pattern breaks
/// glass's identity/animation): glass needs real content behind it to refract, so it carries no
/// flat fill of its own, unlike the quinary-material fallback.
private struct NoticeBackground: ViewModifier {
    var usesGlass: Bool

    func body(content: Content) -> some View {
        if usesGlass {
            content.glassEffect(.regular, in: .rect(cornerRadius: Radius.s))
        } else {
            content.background(.quinary, in: .rect(cornerRadius: Radius.s))
        }
    }
}
#endif
