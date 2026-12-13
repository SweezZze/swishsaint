// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation
import ObjectiveC

/// macOS 27's menu bar allow-list, the one behind its exam (« assessment »)
/// mode, in the private MenuBarClientCore framework: while an assertion is
/// held, only macOS's own items and the listed apps keep their icons. It is
/// found at run time, so a macOS that renames or drops it only makes Curtain
/// unavailable; and macOS drops the assertion with the process, so a crash
/// gives every icon back (measured on 27.0).
enum ForkMenuCurtainVisibility {
    private static let frameworkPath = "/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore"
    private static let configurationInit = NSSelectorFromString("initWithAllowedSystemItems:allowedBundleIdentifiers:")
    private static let activateSelector = NSSelectorFromString("activateWithConfiguration:completionHandler:")
    private static let invalidateSelector = NSSelectorFromString("invalidate")

    private typealias InitFunction = @convention(c) (AnyObject, Selector, NSArray, NSArray) -> AnyObject?
    private typealias ActivateFunction = @convention(c) (AnyObject, Selector, AnyObject,
                                                         @escaping @convention(block) (NSError?) -> Void) -> Void

    private static let classes: (configuration: NSObject.Type, assertion: NSObject.Type)? = {
        guard dlopen(frameworkPath, RTLD_NOW | RTLD_LOCAL) != nil,
              let configuration = NSClassFromString("MBAssessmentModeConfiguration") as? NSObject.Type,
              let assertion = NSClassFromString("MBAssessmentModeAssertion") as? NSObject.Type,
              configuration.instancesRespond(to: configurationInit),
              assertion.instancesRespond(to: activateSelector),
              assertion.instancesRespond(to: invalidateSelector) else { return nil }
        return (configuration, assertion)
    }()

    static var isAvailable: Bool {
        guard #available(macOS 27, *) else { return false }
        return classes != nil
    }

    /// Asks macOS to show only `systemItems` and `bundles`. `completion` runs on
    /// the main queue with the assertion to keep, or nil when macOS refused.
    static func activate(systemItems: [Int], bundles: [String], completion: @escaping (AnyObject?) -> Void) {
        guard isAvailable, let classes,
              let initIMP = class_getMethodImplementation(classes.configuration, configurationInit),
              let activateIMP = class_getMethodImplementation(classes.assertion, activateSelector) else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        let allocated = classes.configuration.perform(NSSelectorFromString("alloc")).takeUnretainedValue()
        // Arrays, not sets: the framework indexes into both lists.
        guard let configuration = unsafeBitCast(initIMP, to: InitFunction.self)(
            allocated, configurationInit, systemItems.map { NSNumber(value: $0) } as NSArray, bundles as NSArray) else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        let assertion = classes.assertion.init()
        unsafeBitCast(activateIMP, to: ActivateFunction.self)(assertion, activateSelector, configuration) { error in
            DispatchQueue.main.async {
                if let error {
                    NSLog("Curtain: macOS refused the menu bar list: \(error.localizedDescription)")
                    completion(nil)
                } else {
                    completion(assertion)
                }
            }
        }
    }

    /// Gives every icon back.
    static func invalidate(_ assertion: AnyObject?) {
        guard let assertion = assertion as? NSObject, assertion.responds(to: invalidateSelector) else { return }
        assertion.perform(invalidateSelector)
    }
}
