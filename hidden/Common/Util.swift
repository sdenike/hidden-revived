//
//  Util.swift
//  vanillaClone
//
//  Created by Thanh Nguyen on 1/29/19.
//  Copyright © 2019 Dwarves Foundation. All rights reserved.
//

import AppKit
import Foundation
import ServiceManagement


class Util {
    
    static func setUpAutoStart(isAutoStart:Bool) {
        let runningApps = NSWorkspace.shared.runningApplications
        let isRunning = !runningApps.filter { $0.bundleIdentifier == Constant.launcherAppId }.isEmpty
        
        SMLoginItemSetEnabled(Constant.launcherAppId as CFString, isAutoStart)
        
        if isRunning {
            DistributedNotificationCenter.default().post(name: Notification.Name("killLauncher"),
                                                         object: Bundle.main.bundleIdentifier!)
        }
    }
    
    static func showPrefWindow() {
        let prefWindow = PreferencesWindowController.shared.window
        prefWindow?.bringToFront()
    }

    /// Opens System Settings at the pane that now owns menu bar item
    /// visibility. The identifier is the Control Center settings extension's
    /// own bundle id, which is where "Allow in the Menu Bar" lives.
    static func openMenuBarSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") else {return}
        NSWorkspace.shared.open(url)
    }

    /// Shown once on the macOS releases that can no longer collapse, so the
    /// missing collapse controls are explained rather than just absent.
    static func showCollapseUnsupportedAlert() {
        let alert = NSAlert()
        alert.messageText = "Hidden Bar can't collapse the menu bar on this version of macOS".localized
        alert.informativeText = "Collapse notice body".localized
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Open Menu Bar Settings...".localized)
        alert.addButton(withTitle: "OK".localized)

        if alert.runModal() == .alertFirstButtonReturn {
            openMenuBarSettings()
        }
    }
   
}
