//
//  SystemCompatibility.swift
//  Hidden Bar
//
//  Copyright © 2026 Dwarves Foundation. All rights reserved.
//

import Foundation

/// Runtime checks for operating system behaviour that Hidden Bar depends on.
enum SystemCompatibility {

    /// The first macOS major version that no longer supports collapsing.
    static let firstUnsupportedMajorVersion = 26

    /// Whether this version of macOS can still collapse the menu bar.
    ///
    /// Hidden Bar collapses by giving its separator status item a length wider
    /// than the screen, which pushes every item to the separator's left off the
    /// edge of the display. macOS 26 stopped letting a status item push its
    /// neighbours past the start of the status item region: once the requested
    /// length would move a neighbour beyond that boundary the system abandons
    /// the push entirely rather than clamping it, so the icons never move and
    /// nothing is hidden. Measured on macOS 27.0 (26A428): on a 1470pt screen a
    /// separator at x=1025 still pushed its neighbour by exactly -179pt at a
    /// length of 180, but at 200 the neighbour snapped back and stayed put.
    ///
    /// `length` is not clamped and the status item windows are still positioned
    /// normally, so there is nothing to correct for — the layout contract the
    /// feature relied on is simply gone, and no public API replaces it. On these
    /// releases the collapse features are switched off and explained rather than
    /// left on screen quietly doing nothing.
    static var isCollapseSupported: Bool {
        isCollapseSupported(on: ProcessInfo.processInfo.operatingSystemVersion)
    }

    /// Injectable form of `isCollapseSupported`, so the version comparison can be
    /// exercised without depending on the OS the tests happen to run on.
    static func isCollapseSupported(on version: OperatingSystemVersion) -> Bool {
        version.majorVersion < firstUnsupportedMajorVersion
    }
}
