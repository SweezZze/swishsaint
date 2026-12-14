// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import AudioToolbox
import CoreAudio
import CoreGraphics
import IOKit

/// Two fingers sliding up or down a side of the trackpad change the
/// brightness or the sound (`ForkTrackpadEdgeSlider` decides).
///
/// ```
///  multitouch thread           pointer input thread          main thread
///  ─────────────────           ────────────────────          ───────────
///  contact frame ─▶ slider ─┬─────────────────────────────▶ brightness, sound
///                           └─ capturesScroll ─▶ scroll tap drops the
///                                                 trackpad's scrolling
/// ```
///
/// Finger positions come from MultitouchSupport, like the official middle
/// click: no event says where on the pad the fingers are. The scroll tap is
/// the only active one of the gestures: while a gesture belongs to a band,
/// the page under the pointer does not scroll along with it.
final class ForkTrackpadEdgeSliderService: @unchecked Sendable {
    static let shared = ForkTrackpadEdgeSliderService()

    // Shared with the multitouch and pointer threads, under `lock`.
    private let lock = NSLock()
    private var slider = ForkTrackpadEdgeSlider()
    /// Momentum after a held-back gesture is held back too, up to the next
    /// gesture's start.
    private var holdsMomentum = false
    /// False while the devices are not ours: a frame still on its way when
    /// they stop changes nothing.
    private var accepting = false
    /// When the pad last sent a frame. Fingers down, it sends them without
    /// pause; a gesture that hears nothing for longer has lost its lift
    /// (a trackpad gone to sleep mid-slide) and lets the scroll go.
    private var lastFrameAt = 0.0
    private static let silenceLimit = 0.5
    private var tap: CFMachPort?
    private var tapSource: CFRunLoopSource?

    // Main thread only.
    private var devices: [UnsafeMutableRawPointer] = []
    private var deviceList: CFArray?
    private var volumeStepper = ForkTrackpadEdgeStepper()
    private var brightnessStepper = ForkTrackpadEdgeStepper()
    private var wakeObserver: NSObjectProtocol?
    private var hotplugPort: IONotificationPortRef?
    private var hotplugIterators: [io_iterator_t] = []
    private(set) var isRunning = false

    private init() {}

    static var isWanted: Bool {
        UserDefaults.standard.bool(forKey: ForkDefaultsKey.edgeSlidersEnabled)
    }

    static func currentConfiguration() -> ForkTrackpadEdgeSlider.Configuration {
        let defaults = UserDefaults.standard
        var configuration = ForkTrackpadEdgeSlider.Configuration()
        configuration.band = ForkTrackpadEdgeBand.stored(defaults.integer(forKey: ForkDefaultsKey.edgeBand)).share
        configuration.gain = ForkTrackpadEdgeSpeed.stored(defaults.integer(forKey: ForkDefaultsKey.edgeSpeed)).gain
        configuration.left = ForkTrackpadEdgeAction.stored(defaults.string(forKey: ForkDefaultsKey.edgeLeftAction),
                                                           default: .brightness)
        configuration.right = ForkTrackpadEdgeAction.stored(defaults.string(forKey: ForkDefaultsKey.edgeRightAction),
                                                            default: .volume)
        return configuration
    }

    // MARK: - Lifecycle

    /// Called by `ForkGestures.sync` with whether the gestures may run at
    /// all; settings are read again on every call.
    func sync(canRun: Bool) {
        guard canRun, Self.isWanted, Multitouch.available else {
            stop()
            return
        }
        let configuration = Self.currentConfiguration()
        lock.withLock { slider.configuration = configuration }
        guard !isRunning else {
            if let port = lock.withLock({ tap }) { CGEvent.tapEnable(tap: port, enable: true) }
            return
        }
        guard installTap() else { return }
        isRunning = true
        startDevices()
        installObservers()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        removeObservers()
        stopDevices()
        removeTap()
        lock.withLock {
            slider = ForkTrackpadEdgeSlider(configuration: slider.configuration)
            holdsMomentum = false
        }
        volumeStepper.reset()
        brightnessStepper.reset()
        soundLevel = nil
    }

    // MARK: - Contact frames (multitouch thread)

    fileprivate func contactFrame(touches: UnsafeMutableRawPointer?, count: Int) {
        let now = ProcessInfo.processInfo.systemUptime
        let fingers = Multitouch.fingers(touches: touches, count: count)
        let adjustment = lock.withLock { () -> ForkTrackpadEdgeSlider.Adjustment? in
            guard accepting else { return nil }
            lastFrameAt = now
            return fingers.flatMap { slider.feed($0) }
        }
        guard let adjustment else { return }
        DispatchQueue.main.async { [weak self] in self?.apply(adjustment) }
    }

    // MARK: - Effects (main thread)

    private func apply(_ adjustment: ForkTrackpadEdgeSlider.Adjustment) {
        guard isRunning else { return }
        switch adjustment.action {
        case .volume:
            if !adjustSound(by: adjustment.delta) {
                postSteps(volumeStepper.steps(for: adjustment.delta), up: Self.soundUpKey, down: Self.soundDownKey)
            }
        case .brightness:
            if !adjustDisplayUnderPointer(by: adjustment.delta) {
                postSteps(brightnessStepper.steps(for: adjustment.delta),
                          up: Self.brightnessUpKey, down: Self.brightnessDownKey)
            }
        case .none:
            break
        }
    }

    // NX_KEYTYPE_SOUND_UP / DOWN, NX_KEYTYPE_BRIGHTNESS_UP / DOWN.
    private static let soundUpKey: Int32 = 0
    private static let soundDownKey: Int32 = 1
    private static let brightnessUpKey: Int32 = 2
    private static let brightnessDownKey: Int32 = 3

    /// Fine steps through the system's own keys: its level and its overlay,
    /// and the official volume keys handling lets them through.
    private func postSteps(_ steps: Int, up: Int32, down: Int32) {
        guard steps != 0 else { return }
        let key = steps > 0 ? up : down
        for _ in 0..<min(abs(steps), 16) {
            PreciseVolumeKeyEvents.fineStep(key).forEach { $0.post(tap: .cghidEventTap) }
        }
    }

    /// The display the pointer is on, when the brightness feature drives it:
    /// external monitors too, smoothly, with its overlay. False when there is
    /// none, and the system keys take over.
    private func adjustDisplayUnderPointer(by delta: Double) -> Bool {
        let service = BrightnessService.shared
        guard let id = Self.pointerDisplay(),
              let display = service.displays.first(where: { $0.id == id }),
              display.isActive, display.method != nil, !service.isDisplayPending(display.id)
        else { return false }
        service.setBrightness(display.brightness + delta, for: display.id, showOSD: true)
        return true
    }

    /// The sound level as this slide left it: read once from the output,
    /// then followed here, so frames that come faster than the output
    /// answers never step back. Read again after a pause.
    private var soundLevel: Double?
    private var soundTouchedAt = 0.0
    private let soundQueue = DispatchQueue(label: "fork.gestures.edgeSound", qos: .userInteractive)
    private var pendingSound: Double?

    /// Sets the output's own level, smoothly and at any pace, with the
    /// app's level overlay. False when the output has no level of its own
    /// (some HDMI and USB outputs), and the system keys take over.
    private func adjustSound(by delta: Double) -> Bool {
        let now = ProcessInfo.processInfo.systemUptime
        if soundLevel == nil || now - soundTouchedAt > 0.4 {
            soundLevel = ForkTrackpadEdgeSound.level()
        }
        guard let current = soundLevel else { return false }
        let level = min(max(current + delta, 0), 1)
        soundLevel = level
        soundTouchedAt = now
        // The write can wait on the device: off the main thread, and a
        // fast slide folds into the newest level.
        let schedule = lock.withLock { () -> Bool in
            defer { pendingSound = level }
            return pendingSound == nil
        }
        if schedule {
            soundQueue.async { [weak self] in
                guard let self, let level = lock.withLock({ () -> Double? in
                    defer { self.pendingSound = nil }
                    return self.pendingSound
                }) else { return }
                AppVolumeMixer.setSystemOutputVolume(level)
            }
        }
        if !NotchService.shared.showVolume(level) {
            BrightnessOSD.show(displayID: Self.pointerDisplay() ?? CGMainDisplayID(), level: level, kind: .volume)
        }
        return true
    }

    private static func pointerDisplay() -> CGDirectDisplayID? {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        return (screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }

    // MARK: - Scroll tap (pointer input thread)

    private func installTap() -> Bool {
        let mask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, userInfo in
                guard let userInfo else { return Unmanaged.passUnretained(event) }
                let service = Unmanaged<ForkTrackpadEdgeSliderService>.fromOpaque(userInfo)
                    .takeUnretainedValue()
                return service.filter(type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        lock.withLock {
            tap = port
            tapSource = source
        }
        if let source { PointerTapRunLoop.add(source) }
        CGEvent.tapEnable(tap: port, enable: true)
        return true
    }

    private func removeTap() {
        let (port, source) = lock.withLock { () -> (CFMachPort?, CFRunLoopSource?) in
            defer {
                tap = nil
                tapSource = nil
            }
            return (tap, tapSource)
        }
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        if let source { PointerTapRunLoop.remove(source, invalidating: port) }
    }

    private func filter(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let port = lock.withLock({ tap }) { CGEvent.tapEnable(tap: port, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard type == .scrollWheel else { return Unmanaged.passUnretained(event) }
        let phase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
        let momentum = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
        // A mouse wheel has neither: it always goes through.
        guard phase != 0 || momentum != 0 else { return Unmanaged.passUnretained(event) }
        let now = ProcessInfo.processInfo.systemUptime
        let held = lock.withLock { () -> Bool in
            if slider.capturesScroll, now - lastFrameAt > Self.silenceLimit {
                slider = ForkTrackpadEdgeSlider(configuration: slider.configuration)
            }
            if slider.capturesScroll {
                holdsMomentum = true
                return true
            }
            if phase != 0 { holdsMomentum = false }
            return momentum != 0 && holdsMomentum
        }
        return held ? nil : Unmanaged.passUnretained(event)
    }

    // MARK: - Devices (main thread)

    private func startDevices() {
        guard deviceList == nil, let list = Multitouch.deviceList() else { return }
        deviceList = list
        lock.withLock {
            slider = ForkTrackpadEdgeSlider(configuration: slider.configuration)
            accepting = true
        }
        for index in 0..<CFArrayGetCount(list) {
            guard let raw = CFArrayGetValueAtIndex(list, index) else { continue }
            let device = UnsafeMutableRawPointer(mutating: raw)
            Multitouch.register(device, forkEdgeSliderContactCallback)
            Multitouch.start(device)
            devices.append(device)
        }
    }

    private func stopDevices() {
        lock.withLock { accepting = false }
        for device in devices {
            Multitouch.unregister(device, forkEdgeSliderContactCallback)
            Multitouch.stop(device)
        }
        devices = []
        deviceList = nil
        lock.withLock { slider = ForkTrackpadEdgeSlider(configuration: slider.configuration) }
    }

    /// Trackpads come and go across sleep and Bluetooth.
    fileprivate func restartDevices() {
        guard isRunning else { return }
        stopDevices()
        startDevices()
    }

    private func installObservers() {
        if wakeObserver == nil {
            wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
            ) { [weak self] _ in self?.restartDevices() }
        }
        guard hotplugPort == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        IONotificationPortSetDispatchQueue(port, DispatchQueue.main)
        let context = Unmanaged.passUnretained(self).toOpaque()
        for notification in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let result = IOServiceAddMatchingNotification(
                port, notification, IOServiceMatching("AppleMultitouchDevice"),
                { context, iterator in
                    while case let entry = IOIteratorNext(iterator), entry != 0 { IOObjectRelease(entry) }
                    guard let context else { return }
                    Unmanaged<ForkTrackpadEdgeSliderService>.fromOpaque(context)
                        .takeUnretainedValue().restartDevices()
                },
                context, &iterator)
            guard result == KERN_SUCCESS else {
                if iterator != 0 { IOObjectRelease(iterator) }
                continue
            }
            // Arms the notification: the devices already there are not news.
            while case let entry = IOIteratorNext(iterator), entry != 0 { IOObjectRelease(entry) }
            hotplugIterators.append(iterator)
        }
        hotplugPort = port
    }

    private func removeObservers() {
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }
        hotplugIterators.forEach { IOObjectRelease($0) }
        hotplugIterators = []
        if let hotplugPort {
            IONotificationPortDestroy(hotplugPort)
            self.hotplugPort = nil
        }
    }
}

/// The default output's level, as the menu bar's sound slider shows it.
enum ForkTrackpadEdgeSound {
    static func level() -> Double? {
        guard let device = AppVolumeMixer.defaultOutputDeviceID() else { return nil }
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                                 mScope: kAudioObjectPropertyScopeOutput,
                                                 mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectHasProperty(device, &address) else { return nil }
        var isSettable = DarwinBoolean(false)
        guard AudioObjectIsPropertySettable(device, &address, &isSettable) == noErr,
              isSettable.boolValue else { return nil }
        var volume: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &volume) == noErr,
              volume.isFinite else { return nil }
        return Double(min(max(volume, 0), 1))
    }
}

// MARK: - MultitouchSupport bridge

private func forkEdgeSliderContactCallback(_ device: UnsafeMutableRawPointer?,
                                           _ touches: UnsafeMutableRawPointer?,
                                           _ count: Int32,
                                           _ timestamp: Double,
                                           _ frame: Int32) -> Int32 {
    ForkTrackpadEdgeSliderService.shared.contactFrame(touches: touches, count: Int(count))
    return 0
}

/// Loaded with dlopen/dlsym like the official middle click's bridge (which
/// is private to its file): a macOS without the framework or its symbols
/// leaves the feature off instead of crashing. Each list holds its own
/// device objects, so starting and stopping ours leaves the middle click's
/// alone.
private enum Multitouch {
    typealias ContactCallback = @convention(c) (
        UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32
    ) -> Int32
    private typealias CreateListFn = @convention(c) () -> Unmanaged<CFArray>?
    private typealias RegisterFn = @convention(c) (UnsafeMutableRawPointer, ContactCallback?) -> Void
    private typealias StartFn = @convention(c) (UnsafeMutableRawPointer, Int32) -> Void
    private typealias StopFn = @convention(c) (UnsafeMutableRawPointer) -> Void

    private static let handle: UnsafeMutableRawPointer? = dlopen(
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
    private static let createListFn: CreateListFn? = symbol("MTDeviceCreateList")
    private static let registerFn: RegisterFn? = symbol("MTRegisterContactFrameCallback")
    private static let unregisterFn: RegisterFn? = symbol("MTUnregisterContactFrameCallback")
    private static let startFn: StartFn? = symbol("MTDeviceStart")
    private static let stopFn: StopFn? = symbol("MTDeviceStop")

    static var available: Bool {
        createListFn != nil && registerFn != nil && unregisterFn != nil && startFn != nil && stopFn != nil
    }

    static func deviceList() -> CFArray? {
        guard let list = createListFn?()?.takeRetainedValue(), CFArrayGetCount(list) > 0 else { return nil }
        return list
    }

    static func register(_ device: UnsafeMutableRawPointer, _ callback: ContactCallback) {
        registerFn?(device, callback)
    }

    static func unregister(_ device: UnsafeMutableRawPointer, _ callback: ContactCallback) {
        unregisterFn?(device, callback)
    }

    static func start(_ device: UnsafeMutableRawPointer) { startFn?(device, 0) }
    static func stop(_ device: UnsafeMutableRawPointer) { stopFn?(device) }

    /// The touch record every multitouch utility relies on: a 96-byte
    /// stride, the identifier at 16, the state at 20 and the normalized
    /// position at 32 and 36. Only fingers actually on the pad count (a
    /// finger hovering or lifting does not). A value out of range means the
    /// layout moved: the frame is skipped rather than misread.
    private static let stride = 96
    private static let touching: ClosedRange<Int32> = 3...4

    static func fingers(touches: UnsafeMutableRawPointer?, count: Int) -> [ForkTrackpadEdgeTouch]? {
        guard count > 0 else { return [] }
        guard let touches, count <= 20 else { return nil }
        var fingers: [ForkTrackpadEdgeTouch] = []
        for index in 0..<count {
            let base = touches.advanced(by: index * stride)
            let id = base.loadUnaligned(fromByteOffset: 16, as: Int32.self)
            let state = base.loadUnaligned(fromByteOffset: 20, as: Int32.self)
            let x = base.loadUnaligned(fromByteOffset: 32, as: Float.self)
            let y = base.loadUnaligned(fromByteOffset: 36, as: Float.self)
            guard (0...7).contains(state), x.isFinite, y.isFinite,
                  x >= -0.2, x <= 1.2, y >= -0.2, y <= 1.2 else { return nil }
            if touching.contains(state) {
                fingers.append(ForkTrackpadEdgeTouch(id: id, x: Double(x), y: Double(y)))
            }
        }
        return fingers
    }

    private static func symbol<T>(_ name: String) -> T? {
        guard let handle, let raw = dlsym(handle, name) else { return nil }
        return unsafeBitCast(raw, to: T.self)
    }
}
