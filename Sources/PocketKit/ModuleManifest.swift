import SwiftUI

/// Runtime description of a module: everything the hub needs to list and open it.
///
/// Build-time facts (module id, entry type, required system permissions) live in
/// `pocket-module.json`, because the hub tooling needs them before compiling.
public struct ModuleManifest: Sendable {
    /// Localized display name shown in the hub list and navigation bar.
    public var name: String
    /// One-line localized description shown under the name.
    public var summary: String
    public var icon: ModuleIcon
    public var presentation: ModulePresentation
    /// Settings rendered by the hub in the module settings screen.
    /// Values live in `ModuleContext.defaults` under each setting's `key`.
    public var settings: [ModuleSetting]

    public init(
        name: String,
        summary: String = "",
        icon: ModuleIcon,
        presentation: ModulePresentation = .hubNavigation,
        settings: [ModuleSetting] = []
    ) {
        self.name = name
        self.summary = summary
        self.icon = icon
        self.presentation = presentation
        self.settings = settings
    }
}

/// SF Symbol on a tinted rounded square, drawn by the hub.
public struct ModuleIcon: Sendable {
    public var symbol: String
    public var tint: Color

    public init(symbol: String, tint: Color) {
        self.symbol = symbol
        self.tint = tint
    }
}

public enum ModulePresentation: Sendable {
    /// The hub wraps the root view in a `NavigationStack` with a "back to hub" button
    /// and a settings button (when the module has settings).
    case hubNavigation
    /// The module controls the whole screen (own tabs, own navigation).
    /// It must call `ModuleContext.exitToHub()` to return.
    case fullScreen
}

/// System permissions a module may need. Declared in `pocket-module.json`
/// (`permissions` array, raw values below) so the hub can add the matching
/// usage descriptions to its Info.plist. Requesting the permission at runtime is
/// the module's job (except notifications, see `ModuleNotifier`).
public enum ModulePermission: String, CaseIterable, Sendable, Codable {
    case notifications
    case camera
    case microphone
    case photos
    case photosAdd
    case location
    case contacts
    case calendar
    case reminders
    case motion
    case health
    case speech
    case faceID
    case bluetooth
}
