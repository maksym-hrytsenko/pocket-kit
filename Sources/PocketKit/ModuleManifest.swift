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

/// The module's icon on the hub home screen: either an image from the module's
/// bundle (its former home-screen app icon, square, without rounded corners: the
/// hub applies the iOS mask) or an SF Symbol on a tinted rounded square.
public struct ModuleIcon: @unchecked Sendable {
    /// Fallback symbol, also used where an image is not available.
    public var symbol: String
    public var tint: Color
    /// Image name in `imageBundle` (asset catalog or loose PNG).
    public var imageName: String?
    public var imageBundle: Bundle?

    public init(symbol: String, tint: Color) {
        self.symbol = symbol
        self.tint = tint
    }

    /// Icon drawn from an image in the module bundle, e.g. `ModuleIcon(image: "AppIcon", bundle: .module, symbol: "eye", tint: .teal)`.
    public init(image name: String, bundle: Bundle, symbol: String, tint: Color) {
        self.symbol = symbol
        self.tint = tint
        self.imageName = name
        self.imageBundle = bundle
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
    case localNetwork
    case mediaLibrary
}
