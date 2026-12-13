// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import CoreAudio
import CoreMediaIO
import Foundation

/// Whether another app uses a microphone or a camera. macOS's allow-list
/// also hides the capsule naming that app (the dot in the corner stays), so
/// Curtain holds no list meanwhile: that warning is never hidden. This app's
/// own recordings (dictation, meetings) do not count, the person started them.
final class ForkMenuCurtainCapture {
    var onChange: (() -> Void)?

    private var processes: [AudioObjectID] = []
    private var cameras: [CMIOObjectID] = []
    private var audioListener: AudioObjectPropertyListenerBlock?
    private var cameraListener: CMIOObjectPropertyListenerBlock?

    init() {
        let audio: AudioObjectPropertyListenerBlock = { [weak self] _, _ in self?.devicesDidChange() }
        let camera: CMIOObjectPropertyListenerBlock = { [weak self] _, _ in self?.devicesDidChange() }
        audioListener = audio
        cameraListener = camera
        if #available(macOS 14.2, *) {
            var list = Self.audioAddress(kAudioHardwarePropertyProcessObjectList)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &list, .main, audio)
        }
        var devices = Self.cameraAddress(CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices))
        CMIOObjectAddPropertyListenerBlock(CMIOObjectID(kCMIOObjectSystemObject), &devices, .main, camera)
        track()
    }

    /// Stops every listener; the monitor is unusable afterwards.
    func stop() {
        untrack()
        if #available(macOS 14.2, *), let audioListener {
            var list = Self.audioAddress(kAudioHardwarePropertyProcessObjectList)
            AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &list, .main, audioListener)
        }
        if let cameraListener {
            var devices = Self.cameraAddress(CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices))
            CMIOObjectRemovePropertyListenerBlock(CMIOObjectID(kCMIOObjectSystemObject), &devices, .main, cameraListener)
        }
        audioListener = nil
        cameraListener = nil
        onChange = nil
    }

    var isActive: Bool {
        if #available(macOS 14.2, *) {
            let own = getpid()
            if processes.contains(where: { Self.uint32(kAudioProcessPropertyIsRunningInput, of: $0) != 0
                                           && pid_t(Self.uint32(kAudioProcessPropertyPID, of: $0)) != own }) {
                return true
            }
        }
        return cameras.contains { Self.cameraIsRunning($0) }
    }

    private func devicesDidChange() {
        untrack()
        track()
        onChange?()
    }

    private func track() {
        if #available(macOS 14.2, *), let audioListener {
            processes = Self.audioObjects()
            var running = Self.audioAddress(kAudioProcessPropertyIsRunningInput)
            for process in processes {
                AudioObjectAddPropertyListenerBlock(process, &running, .main, audioListener)
            }
        }
        if let cameraListener {
            cameras = Self.cameraObjects()
            var running = Self.cameraAddress(CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere))
            for camera in cameras {
                CMIOObjectAddPropertyListenerBlock(camera, &running, .main, cameraListener)
            }
        }
    }

    private func untrack() {
        if #available(macOS 14.2, *), let audioListener {
            var running = Self.audioAddress(kAudioProcessPropertyIsRunningInput)
            for process in processes {
                AudioObjectRemovePropertyListenerBlock(process, &running, .main, audioListener)
            }
        }
        if let cameraListener {
            var running = Self.cameraAddress(CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere))
            for camera in cameras {
                CMIOObjectRemovePropertyListenerBlock(camera, &running, .main, cameraListener)
            }
        }
        processes = []
        cameras = []
    }

    private static func audioAddress(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func cameraAddress(_ selector: CMIOObjectPropertySelector) -> CMIOObjectPropertyAddress {
        CMIOObjectPropertyAddress(mSelector: selector,
                                  mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                  mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
    }

    @available(macOS 14.2, *)
    private static func audioObjects() -> [AudioObjectID] {
        var address = audioAddress(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var objects = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &objects) == noErr else { return [] }
        return objects
    }

    private static func uint32(_ selector: AudioObjectPropertySelector, of object: AudioObjectID) -> UInt32 {
        var address = audioAddress(selector)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr else { return 0 }
        return value
    }

    private static func cameraObjects() -> [CMIOObjectID] {
        var address = cameraAddress(CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices))
        var size: UInt32 = 0
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var objects = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &objects) == noErr else { return [] }
        return objects
    }

    private static func cameraIsRunning(_ camera: CMIOObjectID) -> Bool {
        var address = cameraAddress(CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere))
        var value: UInt32 = 0
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(camera, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size),
                                        &used, &value) == noErr else { return false }
        return value != 0
    }
}
