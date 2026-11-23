import Foundation
import Observation

/// Everything the hub gives a module at runtime. One context per module,
/// created by the hub and reused for as long as the app runs.
///
/// All storage is isolated per module id, so modules can never read or
/// overwrite each other's data.
@MainActor
@Observable
public final class ModuleContext {
    /// Stable module id from `pocket-module.json` (e.g. `"demo"`).
    public let moduleID: String

    /// Per-module preferences (separate `UserDefaults` suite). Use with
    /// `@AppStorage("key", store: context.defaults)`. Settings declared in the
    /// manifest are stored here too.
    @ObservationIgnored public let defaults: UserDefaults

    /// Per-module directory for files (Application Support/Modules/<id>), created on first access.
    @ObservationIgnored public let storageDirectory: URL

    /// Localized display name of the module (from its manifest), as the hub shows it.
    public let moduleName: String

    /// Local notifications scoped to this module and branded with its name and icon.
    @ObservationIgnored public let notifier: ModuleNotifier

    @ObservationIgnored private let exitHandler: @MainActor () -> Void
    @ObservationIgnored private let settingsHandler: @MainActor () -> Void
    @ObservationIgnored private var notificationHandler: (@MainActor ([String: String]) -> Void)?
    @ObservationIgnored private var pendingNotificationPayloads: [[String: String]] = []
    @ObservationIgnored private var refreshHandler: (@MainActor () async -> Void)?
    @ObservationIgnored private var routeHandler: (@MainActor (String) -> Void)?
    @ObservationIgnored private var pendingRoutes: [String] = []
    @ObservationIgnored private var openFileHandler: (@MainActor (URL) -> Void)?
    @ObservationIgnored private var pendingFiles: [URL] = []

    public init(
        moduleID: String,
        defaults: UserDefaults,
        storageDirectory: URL,
        moduleName: String? = nil,
        iconFileURL: URL? = nil,
        exitToHub: @escaping @MainActor () -> Void = {},
        showSettings: @escaping @MainActor () -> Void = {}
    ) {
        self.moduleID = moduleID
        self.defaults = defaults
        self.storageDirectory = storageDirectory
        self.moduleName = moduleName ?? moduleID
        self.notifier = ModuleNotifier(moduleID: moduleID, moduleName: moduleName, iconFileURL: iconFileURL)
        self.exitHandler = exitToHub
        self.settingsHandler = showSettings
    }

    /// Closes the module and returns to the hub list.
    public func exitToHub() { exitHandler() }

    /// Opens the hub-rendered settings screen of this module.
    public func showSettings() { settingsHandler() }

    /// Returns the storage directory, creating it if needed.
    public func ensureStorageDirectory() throws -> URL {
        try FileManager.default.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
        return storageDirectory
    }

    /// Registers a handler for responses to this module's notifications: a tap or an
    /// action button. The `userInfo` passed to `ModuleNotifier.schedule` is delivered
    /// here; for an action button the payload also holds `ModuleNotifier.actionKey`.
    /// A plain tap opens the module first; an action does not. Responses that arrive
    /// before the handler is set (cold start) are delivered as soon as it is set.
    public func onNotificationTap(_ handler: @escaping @MainActor ([String: String]) -> Void) {
        notificationHandler = handler
        let pending = pendingNotificationPayloads
        pendingNotificationPayloads = []
        pending.forEach(handler)
    }

    /// Called by the hub when the user responds to one of this module's notifications.
    public func deliverNotificationTap(_ payload: [String: String]) {
        if let handler = notificationHandler {
            handler(payload)
        } else {
            pendingNotificationPayloads.append(payload)
        }
    }

    /// Registers a handler for deep links into this module: the `route` of a tapped
    /// notification (`ModuleNotifier.schedule(route:)`) or of a `pockethub://<id>/<route>`
    /// URL. The hub has already opened the module; show the screen the route names
    /// ("" means the first screen). On a tap it runs after `onNotificationTap`.
    /// Routes that arrive before the handler is set (cold start) are delivered as
    /// soon as it is set, the latest one only.
    public func onOpenRoute(_ handler: @escaping @MainActor (String) -> Void) {
        routeHandler = handler
        let pending = pendingRoutes.last
        pendingRoutes = []
        if let pending { handler(pending) }
    }

    /// Called by the hub when a deep link into this module is opened.
    public func deliverRoute(_ route: String) {
        if let handler = routeHandler {
            handler(route)
        } else {
            pendingRoutes.append(route)
        }
    }

    /// Deep link to a screen of this module, e.g. for a share sheet or a shortcut.
    public func link(to route: String = "") -> URL {
        notifier.link(to: route).url
    }

    /// Registers work that keeps the module up to date while it is not on screen,
    /// such as topping up its rolling window of notifications. The hub runs it every
    /// time the app becomes active and during opportunistic background refreshes
    /// (iOS decides when, so treat those as a bonus). Set it in `HubModule.didLaunch`.
    public func onRefresh(_ handler: @escaping @MainActor () async -> Void) {
        refreshHandler = handler
    }

    /// Called by the hub; runs the handler set with `onRefresh`, if any.
    public func performRefresh() async {
        await refreshHandler?()
    }

    /// Registers a handler for files the user opens in Pocket (AirDrop, Files, "Open in…")
    /// whose extension the module declares in `documentTypes` of `pocket-module.json`.
    /// The hub opens the module first. Files that arrive before the handler is set
    /// are delivered as soon as it is set. The URL may be security-scoped.
    public func onOpenFile(_ handler: @escaping @MainActor (URL) -> Void) {
        openFileHandler = handler
        let pending = pendingFiles
        pendingFiles = []
        pending.forEach(handler)
    }

    /// Called by the hub when a file for this module is opened.
    public func deliverOpenFile(_ url: URL) {
        if let handler = openFileHandler {
            handler(url)
        } else {
            pendingFiles.append(url)
        }
    }
}

public extension ModuleContext {
    /// Name of the per-module `UserDefaults` suite.
    nonisolated static func defaultsSuiteName(for moduleID: String) -> String {
        "pocket.module.\(moduleID)"
    }

    /// In-memory-ish context for SwiftUI previews and unit tests.
    static func preview(moduleID: String = "preview") -> ModuleContext {
        let suite = "pocket.preview.\(moduleID)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite, isDirectory: true)
        return ModuleContext(moduleID: moduleID, defaults: defaults, storageDirectory: directory)
    }
}
