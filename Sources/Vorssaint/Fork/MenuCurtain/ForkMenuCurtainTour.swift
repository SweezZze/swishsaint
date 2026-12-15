// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import SwiftUI

/// The guided tour drawn over the menu bar: the screen dims around Curtain's
/// icon, its two zones get framed, and a bubble under it says what to do.
///
/// Two windows: a dimming layer that lets every click through (the person
/// clicks the real icon at the tour's request), and the bubble, which takes
/// the clicks on its buttons.
final class ForkMenuCurtainTour {
    static let shared = ForkMenuCurtainTour()

    /// Curtain's icon and its display, top-left origin; nil once it is gone.
    typealias Geometry = () -> (toggle: CGRect, display: CGRect)?

    private let model = ForkMenuCurtainTourModel()
    private var overlay: NSPanel?
    private var dimView: ForkMenuCurtainDimView?
    private var bubble: ForkMenuCurtainTourPanel?
    private var bubbleHost: NSHostingController<ForkMenuCurtainTourBubble>?
    private var geometry: Geometry?
    private var refreshTimer: Timer?
    private var observers: [NSObjectProtocol] = []

    var isActive: Bool { overlay != nil }

    private init() {}

    /// False when Curtain's icon has no place on screen to point at.
    @discardableResult
    func start(geometry: @escaping Geometry) -> Bool {
        close()
        guard let place = geometry() else { return false }
        self.geometry = geometry
        model.state = ForkMenuCurtainTourState()
        model.text = ForkMenuCurtainStrings.strings(L10n.shared.language)
        model.onNext = { [weak self] in self?.next() }
        model.onSkip = { [weak self] in self?.close() }

        // Known before the views are made: a hosting view sizes its window
        // to what the view asks for, and an empty display would ask for nothing.
        model.display = place.display
        model.toggle = Self.local(place.toggle, in: place.display)
        let overlay = Self.clickThroughPanel(frame: Self.cocoa(place.display))
        // The dimming is drawn by AppKit, the ring and the zones by SwiftUI on top.
        let dimming = ForkMenuCurtainDimView(frame: CGRect(origin: .zero, size: place.display.size))
        let marks = NSHostingView(rootView: ForkMenuCurtainTourOverlay(model: model))
        marks.sizingOptions = []
        marks.frame = dimming.bounds
        marks.autoresizingMask = [.width, .height]
        dimming.addSubview(marks)
        overlay.contentView = dimming
        dimView = dimming
        self.overlay = overlay

        let host = NSHostingController(rootView: ForkMenuCurtainTourBubble(model: model))
        let bubble = ForkMenuCurtainTourPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                              backing: .buffered, defer: false)
        Self.configure(bubble)
        bubble.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
        bubble.contentViewController = host
        self.bubble = bubble
        bubbleHost = host

        layout()
        // Shown without taking the keyboard: whatever the person is typing
        // stays theirs. A click in the bubble gives it Escape and Return.
        Self.fadeIn(overlay)
        Self.fadeIn(bubble)
        refreshZones()
        // Icons dragged meanwhile, or a display that changes: drawn where they are.
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.refreshZones()
        }
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.layout() })
        return true
    }

    func close() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers = []
        if let overlay { Self.fadeOut(overlay) }
        if let bubble { Self.fadeOut(bubble) }
        overlay = nil
        dimView = nil
        bubble = nil
        bubbleHost = nil
        geometry = nil
        model.onNext = nil
        model.onSkip = nil
    }

    /// The person clicked Curtain's icon.
    func toggled(hidden: Bool) {
        guard isActive else { return }
        model.state.toggled(hidden: hidden)
        layout()
    }

    /// The hide asked for did not happen; `message` says why.
    func failed(_ message: String?) {
        guard isActive else { return }
        model.state.failed(message)
        layout()
    }

    private func next() {
        guard model.state.next() else {
            close()
            return
        }
        layout()
    }

    // MARK: Placement

    /// Places both windows from Curtain's icon as it is now.
    private func layout() {
        guard let overlay, let bubble, let bubbleHost else { return }
        guard let place = geometry?() else {
            close()
            return
        }
        overlay.setFrame(Self.cocoa(place.display), display: true)
        model.display = place.display
        model.toggle = Self.local(place.toggle, in: place.display)
        dimView?.holes = model.holes
        let size = bubbleHost.view.fittingSize
        let origin = ForkMenuCurtainTourLayout.bubbleOrigin(size: size, under: place.toggle, display: place.display)
        let frame = Self.cocoa(CGRect(origin: origin, size: size))
        if bubble.frame != frame {
            // Glides to its new size and place once on screen.
            bubble.setFrame(frame, display: true, animate: bubble.isVisible)
        }
    }

    /// Reads the icons around Curtain's, for the zones' frames.
    private func refreshZones() {
        guard isActive, let place = geometry?() else { return }
        guard AXIsProcessTrusted() else {
            apply(items: [], place: place)
            return
        }
        ForkMenuCurtainInventory.snapshot { [weak self] snapshot in
            guard let self, self.isActive, let place = self.geometry?() else { return }
            self.apply(items: snapshot.items, place: place)
        }
    }

    private func apply(items: [ForkMenuCurtainItem], place: (toggle: CGRect, display: CGRect)) {
        let zones = ForkMenuCurtainTourLayout.zones(items: items, toggle: place.toggle, display: place.display)
        model.hiddenZone = Self.local(zones.hidden, in: place.display)
        model.visibleZone = Self.local(zones.visible, in: place.display)
        model.locked = ForkMenuCurtainTourLayout.locked(items: items, toggle: place.toggle, display: place.display)
            .map { Self.local($0, in: place.display) }
        layout()
    }

    private static func local(_ rect: CGRect, in display: CGRect) -> CGRect {
        rect.offsetBy(dx: -display.minX, dy: -display.minY)
    }

    /// Top-left screen coordinates to AppKit's, from the primary display.
    static func cocoa(_ rect: CGRect) -> CGRect {
        let height = NSScreen.screens.first?.frame.height ?? rect.maxY
        return CGRect(x: rect.minX, y: height - rect.maxY, width: rect.width, height: rect.height)
    }

    static func fadeIn(_ panel: NSPanel) {
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
    }

    static func fadeOut(_ panel: NSPanel) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: {
            panel.orderOut(nil)
        })
    }

    /// Above the menu bar and its icons, and every click goes through it.
    static func clickThroughPanel(frame: CGRect) -> NSPanel {
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        configure(panel)
        panel.level = .popUpMenu
        panel.ignoresMouseEvents = true
        return panel
    }

    private static func configure(_ panel: NSPanel) {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    }
}

/// Can take Escape and the Return key, once clicked, without bringing the
/// app forward.
private final class ForkMenuCurtainTourPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class ForkMenuCurtainTourModel: ObservableObject {
    @Published var state = ForkMenuCurtainTourState()
    @Published var text = ForkMenuCurtainStrings.strings(.enUS)
    @Published var display = CGRect.zero
    /// In the overlay's own coordinates (top-left of Curtain's display).
    @Published var toggle = CGRect.zero
    @Published var hiddenZone: CGRect?
    @Published var visibleZone: CGRect?
    @Published var locked: [CGRect] = []
    var onNext: (() -> Void)?
    var onSkip: (() -> Void)?

    /// Where the dimming opens: the icon, and its zones at the second step.
    var holes: [CGRect] {
        var rects = [toggle.insetBy(dx: -4, dy: -1)]
        if state.step == .zones {
            if let hiddenZone { rects.append(hiddenZone) }
            if let visibleZone { rects.append(visibleZone) }
        }
        return rects
    }

    var title: String {
        switch state.step {
        case .welcome: return text.tourWelcomeTitle
        case .zones: return text.tourZonesTitle
        case .tryHide: return text.tourTryTitle
        case .tryShow: return text.tourShowTitle
        case .done: return text.tourDoneTitle
        }
    }

    var body: String {
        switch state.step {
        case .welcome: return text.tourWelcomeBody
        case .zones: return text.tourZonesBody
        case .tryHide: return text.tourTryBody
        case .tryShow: return text.tourShowBody
        case .done: return text.tourDoneBody
        }
    }
}

// MARK: - Views

/// The tour's colors: warm for what gets hidden, fresh for what stays, grey
/// while Curtain is closed and takes no new icon.
enum ForkMenuCurtainTint {
    static let hidden = Color(red: 1.0, green: 0.6, blue: 0.2)
    static let visible = Color(red: 0.22, green: 0.8, blue: 0.5)
    static let closed = Color(white: 0.62)
}

/// The dimmed screen with holes where the tour points, a ripple on the icon
/// to click, and the two zones framed and named.
private struct ForkMenuCurtainTourOverlay: View {
    @ObservedObject var model: ForkMenuCurtainTourModel

    private var showsZones: Bool { model.state.step == .zones }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .frame(width: model.display.width, height: model.display.height)
            if showsZones {
                ForkMenuCurtainZoneMarks(hidden: model.hiddenZone, visible: model.visibleZone,
                                         locked: model.locked, text: model.text)
                    .transition(.opacity)
            } else {
                ForkMenuCurtainRipple(tint: .accentColor)
                    .frame(width: model.toggle.height + 10, height: model.toggle.height + 10)
                    .position(x: model.toggle.midX, y: model.toggle.midY)
                    .transition(.opacity)
            }
        }
        .frame(width: model.display.width, height: model.display.height, alignment: .topLeading)
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.3), value: model.state.step)
    }
}

/// Rings that grow from an icon and fade, one after the other: « here ».
struct ForkMenuCurtainRipple: View {
    let tint: Color
    private static let period = 1.6

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<2, id: \.self) { index in
                    let phase = ((time / Self.period) + Double(index) / 2).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(tint, lineWidth: 2.5)
                        .scaleEffect(0.8 + phase * 0.9)
                        .opacity((1 - phase) * 0.9)
                }
                Circle()
                    .stroke(tint.opacity(0.9), lineWidth: 2)
                    .shadow(color: tint.opacity(0.7), radius: 6)
            }
        }
    }
}

/// The dimmed display, open where the tour points. A new set of holes fades in.
final class ForkMenuCurtainDimView: NSView {
    var holes: [CGRect] = [] {
        didSet {
            guard holes != oldValue else { return }
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.3
            layer?.add(fade, forKey: "holes")
            needsDisplay = true
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(rect: bounds)
        path.windingRule = .evenOdd
        for hole in holes { path.append(NSBezierPath(roundedRect: hole, xRadius: 7, yRadius: 7)) }
        NSColor.black.withAlphaComponent(0.4).setFill()
        path.fill()
    }
}

/// The two zones framed on the menu bar and named under it: warm for the
/// icons that get hidden, fresh for those that always stay. Closed, Curtain
/// takes no new icon: its zone turns grey, says to open it, and its icon ripples.
struct ForkMenuCurtainZoneMarks: View {
    let hidden: CGRect?
    let visible: CGRect?
    /// Icons in the hidden zone that stay all the same, each with a padlock.
    var locked: [CGRect] = []
    var toggle: CGRect?
    var closed = false
    let text: ForkMenuCurtainStrings

    @State private var shown = false
    private static let motion = Animation.spring(response: 0.3, dampingFraction: 0.86)

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let hidden, hidden.width > 0 {
                zone(hidden, tint: closed ? ForkMenuCurtainTint.closed : ForkMenuCurtainTint.hidden)
                caption(closed ? text.dragClosed : text.tourZoneHidden,
                        symbol: closed ? "hand.tap.fill" : "eye.slash.fill",
                        tint: closed ? ForkMenuCurtainTint.closed : ForkMenuCurtainTint.hidden,
                        under: hidden, row: 0)
                if !locked.isEmpty {
                    caption(text.zoneLocked, symbol: "lock.fill", tint: Color(white: 0.45), under: hidden, row: 1,
                            small: true)
                }
            }
            if let visible, visible.width > 0 {
                zone(visible, tint: ForkMenuCurtainTint.visible)
                caption(text.tourZoneVisible, symbol: "eye.fill", tint: ForkMenuCurtainTint.visible,
                        under: visible, row: 0)
            }
            ForEach(Array(locked.enumerated()), id: \.offset) { _, icon in
                Image(systemName: "lock.fill")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 13, height: 13)
                    .background(Color(white: 0.45), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 1))
                    .shadow(color: .black.opacity(0.3), radius: 2)
                    .position(x: icon.maxX - 3, y: icon.maxY - 4)
            }
            if closed, let toggle {
                ForkMenuCurtainRipple(tint: ForkMenuCurtainTint.hidden)
                    .frame(width: toggle.height + 10, height: toggle.height + 10)
                    .position(x: toggle.midX, y: toggle.midY)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .opacity(shown ? 1 : 0)
        .offset(y: shown ? 0 : -4)
        .animation(Self.motion, value: hidden)
        .animation(Self.motion, value: visible)
        .animation(Self.motion, value: locked)
        .animation(.easeInOut(duration: 0.25), value: closed)
        .onAppear { withAnimation(.easeOut(duration: 0.22)) { shown = true } }
    }

    private func zone(_ rect: CGRect, tint: Color) -> some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(LinearGradient(colors: [tint.opacity(0.34), tint.opacity(0.12)], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(tint.opacity(0.95), lineWidth: 1.5))
            .shadow(color: tint.opacity(0.55), radius: 8)
            .frame(width: rect.width, height: rect.height)
            .offset(x: rect.minX, y: rect.minY)
    }

    private func caption(_ label: String, symbol: String, tint: Color, under rect: CGRect, row: Int,
                         small: Bool = false) -> some View {
        Label(label, systemImage: symbol)
            .font(small ? .caption2.weight(.medium) : .caption.weight(.semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, small ? 7 : 9)
            .padding(.vertical, small ? 2 : 4)
            .background(Capsule().fill(LinearGradient(colors: [tint, tint.opacity(0.82)],
                                                      startPoint: .top, endPoint: .bottom)))
            .shadow(color: tint.opacity(0.45), radius: 5, y: 1)
            .frame(maxWidth: 300)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: max(rect.width, 300), alignment: .center)
            .offset(x: rect.midX - max(rect.width, 300) / 2, y: rect.maxY + 7 + CGFloat(row) * 28)
    }
}

/// The bubble under the icon: the step's words, a small drawing of the
/// zones at the second step, dots for the progress and the buttons.
private struct ForkMenuCurtainTourBubble: View {
    @ObservedObject var model: ForkMenuCurtainTourModel

    private var waitsForClick: Bool {
        model.state.step == .tryHide || model.state.step == .tryShow
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                Text(model.title)
                    .font(.headline)
                if model.state.step == .zones {
                    ForkMenuCurtainTourDemo(text: model.text)
                        .frame(height: 54)
                }
                if let note = model.state.note {
                    Label(note, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(ForkMenuCurtainTint.hidden)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(model.body)
                        .fixedSize(horizontal: false, vertical: true)
                    if model.state.step == .zones {
                        Label(model.text.tourOpenFirst, systemImage: "hand.tap.fill")
                            .font(.caption)
                            .foregroundStyle(ForkMenuCurtainTint.hidden)
                            .fixedSize(horizontal: false, vertical: true)
                        Label(model.text.tourLockedNote, systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .id(model.state.step)
            .transition(.opacity.combined(with: .offset(y: 3)))
            HStack(spacing: 6) {
                ForEach(ForkMenuCurtainTourStep.allCases, id: \.self) { step in
                    Capsule()
                        .fill(step == model.state.step ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: step == model.state.step ? 16 : 6, height: 6)
                }
                Spacer(minLength: 12)
                if model.state.step != .done {
                    Button(model.text.tourSkip) { model.onSkip?() }
                        .keyboardShortcut(.cancelAction)
                }
                Button(model.state.step == .done ? model.text.tourFinish : model.text.tourNext) { model.onNext?() }
                    .keyboardShortcut(waitsForClick ? nil : .defaultAction)
                    .buttonStyle(ForkMenuCurtainTourButtonStyle())
            }
        }
        .animation(.easeInOut(duration: 0.25), value: model.state)
        .font(.callout)
        .padding(16)
        .frame(width: 320, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.secondary.opacity(0.22), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
        .padding(14)
        .onExitCommand { model.onSkip?() }
    }
}

/// The bubble's main button, in the accent color even while the app is in
/// the background (the bubble never takes the focus by itself).
private struct ForkMenuCurtainTourButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.accentColor.opacity(configuration.isPressed ? 0.75 : 1)))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A tiny menu bar: an icon held with ⌘ slides from the visible zone,
/// across Curtain's icon, into the hidden one, again and again.
private struct ForkMenuCurtainTourDemo: View {
    let text: ForkMenuCurtainStrings
    @State private var moved = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let middle = width / 2
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(height: 24)
                RoundedRectangle(cornerRadius: 5).fill(Color.orange.opacity(0.22))
                    .frame(width: middle - 14, height: 20).offset(x: 2, y: 2)
                RoundedRectangle(cornerRadius: 5).fill(Color.green.opacity(0.22))
                    .frame(width: middle - 14, height: 20).offset(x: middle + 12, y: 2)
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 20, height: 24)
                    .offset(x: middle - 10)
                HStack(spacing: 4) {
                    Image(systemName: "app.fill").font(.system(size: 14))
                    Text("⌘").font(.caption2.weight(.bold))
                        .padding(.horizontal, 3)
                        .background(Color.accentColor.opacity(0.25), in: RoundedRectangle(cornerRadius: 3))
                }
                .frame(height: 24)
                .offset(x: moved ? middle * 0.35 : middle * 1.35)
                Text(text.tourZoneHidden).font(.caption2).foregroundStyle(.orange)
                    .frame(width: middle - 10).offset(y: 30)
                Text(text.tourZoneVisible).font(.caption2).foregroundStyle(.green)
                    .frame(width: middle - 10).offset(x: middle + 10, y: 30)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: false)) { moved = true }
        }
    }
}

