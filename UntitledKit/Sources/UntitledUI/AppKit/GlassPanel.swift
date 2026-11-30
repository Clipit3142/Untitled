#if canImport(AppKit) && canImport(SwiftUI)
import AppKit
import SwiftUI

/// A borderless floating panel whose content sits on system glass (NSGlassEffectView).
/// Used for exactly two of the three custom glass surfaces: the menu bar panel and Quick Rename (3.16).
final class GlassPanel: NSPanel {
    /// Called for Esc and for clicks outside, so the owner can close it (N2).
    var onDismiss: () -> Void = {}
    /// The screen rect of whatever the caller used to open this panel (e.g. the status item's
    /// button). A click there is a toggle the opener's own action already handles on mouse up —
    /// without excluding it, the outside-click monitor's mouse-DOWN handler fires first and
    /// closes the panel, so the opener's action then sees it already closed and reopens it,
    /// making a second click on the opener never actually close the panel (N2).
    var excludedFromOutsideClick: (() -> NSRect?)?
    private var outsideClickMonitor: Any?
    private let acceptsKey: Bool
    private var computeFrame: ((NSSize) -> NSRect)?

    init<Content: View>(rootView: Content, acceptsKey: Bool) {
        self.acceptsKey = acceptsKey
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
                   backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        collectionBehavior = [.transient, .moveToActiveSpace, .fullScreenAuxiliary]
        animationBehavior = .utilityWindow

        let glass = NSGlassEffectView()
        glass.cornerRadius = Radius.panel
        // The content reports its own size via GeometryReader rather than being measured by
        // AppKit afterward: NSHostingView's `fittingSize`/`intrinsicContentSize` resolve through
        // Auto Layout constraint solving, which NSGlassEffectView's frame-based contentView
        // sizing never gives them anything to solve, so both reliably report zero here.
        let hosting = NSHostingView(rootView: rootView.background(SizeReporter { [weak self] size in
            self?.contentSizeDidChange(size)
        }))
        glass.contentView = hosting
        contentView = glass
    }

    override var canBecomeKey: Bool { acceptsKey }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onDismiss()
    }

    private func contentSizeDidChange(_ size: CGSize) {
        guard let computeFrame, size.width > 0, size.height > 0 else { return }
        setFrame(computeFrame(NSSize(width: size.width, height: size.height)), display: true)
    }

    /// Shows the panel at a frame computed from the content's size, with the 0.35 s panel-open
    /// spring approximated by a short fade (AppKit), or no animation with Reduce Motion.
    /// `computeFrame` runs once immediately with a reasonable guessed size so the panel appears
    /// without delay, then again whenever `SizeReporter` reports the real measured size — which
    /// only happens once SwiftUI actually lays the content out, shortly after the window is
    /// ordered onto the window server, not before.
    func present(computeFrame: @escaping (NSSize) -> NSRect) {
        self.computeFrame = computeFrame
        setFrame(computeFrame(NSSize(width: Metrics.menuBarPanelWidth, height: 300)), display: true)
        alphaValue = 0
        if acceptsKey { makeKeyAndOrderFront(nil) } else { orderFrontRegardless() }
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.resolved(Motion.panelOpen, reduceMotion: reduceMotion).duration
            animator().alphaValue = 1
        }
        startMonitoringOutsideClicks()
    }

    func dismissPanel() {
        stopMonitoringOutsideClicks()
        orderOut(nil)
    }

    private func startMonitoringOutsideClicks() {
        stopMonitoringOutsideClicks()
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let excluded = self.excludedFromOutsideClick?(), excluded.contains(NSEvent.mouseLocation) { return }
                self.onDismiss()
            }
        }
    }

    private func stopMonitoringOutsideClicks() {
        if let outsideClickMonitor { NSEvent.removeMonitor(outsideClickMonitor) }
        outsideClickMonitor = nil
    }
}

/// Reports a view's rendered size via `GeometryReader`, bypassing AppKit's unreliable
/// after-the-fact measurement of SwiftUI content hosted in an `NSHostingView`.
private struct SizeReporter: View {
    var onChange: (CGSize) -> Void

    var body: some View {
        GeometryReader { proxy in
            Color.clear.preference(key: SizeKey.self, value: proxy.size)
        }
        .onPreferenceChange(SizeKey.self, perform: onChange)
    }
}

private struct SizeKey: PreferenceKey {
    static let defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) { value = nextValue() }
}

extension ScreenRect {
    init(_ rect: NSRect) {
        self.init(x: rect.origin.x, y: rect.origin.y, width: rect.width, height: rect.height)
    }

    var nsRect: NSRect { NSRect(x: x, y: y, width: width, height: height) }
}
#endif
