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

    /// Local notifications scoped to this module.
    @ObservationIgnored public let notifier: ModuleNotifier

    @ObservationIgnored private let exitHandler: @MainActor () -> Void
    @ObservationIgnored private let settingsHandler: @MainActor () -> Void
    @ObservationIgnored private var notificationHandler: (@MainActor ([String: String]) -> Void)?
    @ObservationIgnored private var pendingNotificationPayload: [String: String]?

    public init(
        moduleID: String,
        defaults: UserDefaults,
        storageDirectory: URL,
        exitToHub: @escaping @MainActor () -> Void = {},
        showSettings: @escaping @MainActor () -> Void = {}
    ) {
        self.moduleID = moduleID
        self.defaults = defaults
        self.storageDirectory = storageDirectory
        self.notifier = ModuleNotifier(moduleID: moduleID)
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

    /// Registers a handler for taps on this module's notifications. The `userInfo`
    /// passed to `ModuleNotifier.schedule` is delivered here. If a notification was
    /// tapped before the handler was set (cold start), it is delivered immediately.
    public func onNotificationTap(_ handler: @escaping @MainActor ([String: String]) -> Void) {
        notificationHandler = handler
        if let payload = pendingNotificationPayload {
            pendingNotificationPayload = nil
            handler(payload)
        }
    }

    /// Called by the hub when the user taps one of this module's notifications.
    public func deliverNotificationTap(_ payload: [String: String]) {
        if let handler = notificationHandler {
            handler(payload)
        } else {
            pendingNotificationPayload = payload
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
