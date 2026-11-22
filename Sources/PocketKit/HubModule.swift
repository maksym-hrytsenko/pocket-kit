import SwiftUI

/// Version of the module contract. Bump it only on breaking changes and keep
/// `CONTRACT_VERSION` at the repository root in sync (a test checks this).
/// Every module declares the contract it was written for in `pocket-module.json`;
/// the hub tooling refuses to build a module with a different version.
public enum PocketContract {
    public static let version = 1
}

/// The single entry point of a module embedded into the Pocket hub.
///
/// A module is a Swift package in its own repository. Its library product exposes
/// exactly one type conforming to `HubModule`; the hub discovers it through
/// `pocket-module.json` (`entry` field) and never touches anything else in the module.
///
/// ```swift
/// public enum NotesModule: HubModule {
///     public static var manifest: ModuleManifest {
///         ModuleManifest(
///             name: String(localized: "notes.name", bundle: .module),
///             summary: String(localized: "notes.summary", bundle: .module),
///             icon: ModuleIcon(symbol: "note.text", tint: .orange)
///         )
///     }
///
///     public static func makeRootView(context: ModuleContext) -> some View {
///         NotesRootView(context: context)
///     }
/// }
/// ```
@MainActor
public protocol HubModule {
    associatedtype RootView: View

    /// Name, icon, presentation style and settings shown by the hub.
    /// Evaluated lazily, so localized strings follow the current app language.
    static var manifest: ModuleManifest { get }

    /// Builds the module's first screen. Called each time the module is opened.
    ///
    /// With `.hubNavigation` presentation (the default) the view is placed inside a
    /// hub-owned `NavigationStack`: use `NavigationLink` / `navigationDestination`,
    /// but do not create another `NavigationStack`.
    /// With `.fullScreen` presentation the module owns the whole screen and must
    /// offer a way back via `context.exitToHub()`.
    @ViewBuilder
    static func makeRootView(context: ModuleContext) -> RootView

    /// Called once per app launch for every module, before any of them is opened,
    /// including background launches (notification actions, background refresh).
    /// Use it to register `context.onRefresh` and `context.onNotificationTap` handlers
    /// that must work without the module's screen. Optional; keep it fast.
    static func didLaunch(context: ModuleContext)
}

public extension HubModule {
    static func didLaunch(context: ModuleContext) {}
}
