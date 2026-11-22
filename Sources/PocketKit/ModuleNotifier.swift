import Foundation
import UserNotifications

/// Local notifications scoped to one module.
///
/// Identifiers passed in are short module-local ids ("daily", "break-3"); the
/// notifier prefixes them with the module id, tags each request so the hub can
/// open the right module on tap, and only ever cancels the module's own requests.
///
/// iOS keeps at most 64 pending local notifications per app, and that budget is
/// shared by every module in the hub: schedule a rolling window, not months ahead.
public struct ModuleNotifier: Sendable {
    /// `userInfo` key holding the module id of a notification.
    public static let moduleKey = "pocket.module"

    /// Payload key with the module-local id of the action button the user pressed.
    /// Absent for a plain tap on the notification.
    public static let actionKey = "pocket.action"

    public enum Trigger: Sendable, Equatable {
        /// Fire once after the given number of seconds (minimum 1).
        case after(TimeInterval)
        /// Fire at matching date components (e.g. hour+minute for a daily reminder).
        case calendar(DateComponents, repeats: Bool)
    }

    public let moduleID: String

    public init(moduleID: String) {
        self.moduleID = moduleID
    }

    /// Full identifier used in `UNUserNotificationCenter`.
    public func qualifiedID(_ localID: String) -> String {
        "\(moduleID).\(localID)"
    }

    /// Module-local id for a full identifier, or nil if it belongs to another module.
    public func localID(from qualifiedID: String) -> String? {
        let prefix = "\(moduleID)."
        guard qualifiedID.hasPrefix(prefix) else { return nil }
        return String(qualifiedID.dropFirst(prefix.count))
    }

    /// Asks for alert/sound/badge permission (shared by the whole hub). Returns whether it is granted.
    @discardableResult
    public func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// Schedules (or replaces) a notification with a module-local id.
    public func schedule(
        id localID: String,
        title: String,
        body: String,
        trigger: Trigger,
        userInfo: [String: String] = [:],
        category: String? = nil,
        thread: String? = nil
    ) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.threadIdentifier = thread.map(qualifiedID) ?? moduleID
        if let category {
            content.categoryIdentifier = qualifiedID(category)
        }
        var info: [String: String] = userInfo
        info[Self.moduleKey] = moduleID
        content.userInfo = info

        let request = UNNotificationRequest(
            identifier: qualifiedID(localID),
            content: content,
            trigger: Self.makeTrigger(trigger)
        )
        try await UNUserNotificationCenter.current().add(request)
    }

    public func cancel(ids localIDs: [String]) {
        let ids = localIDs.map(qualifiedID)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    /// Cancels every pending and delivered notification of this module.
    public func cancelAll() async {
        let ids = await pendingIDs()
        cancel(ids: ids)
        let center = UNUserNotificationCenter.current()
        let delivered = await center.deliveredNotifications()
            .map(\.request.identifier)
            .filter { localID(from: $0) != nil }
        center.removeDeliveredNotifications(withIdentifiers: delivered)
    }

    /// Module-local ids of pending notifications.
    public func pendingIDs() async -> [String] {
        await UNUserNotificationCenter.current().pendingNotificationRequests()
            .compactMap { localID(from: $0.identifier) }
    }

    /// This module's notifications still shown in Notification Center.
    public func delivered() async -> [DeliveredNotification] {
        await UNUserNotificationCenter.current().deliveredNotifications().compactMap { notification in
            guard let id = localID(from: notification.request.identifier) else { return nil }
            return DeliveredNotification(
                id: id,
                date: notification.date,
                userInfo: Self.stringPayload(notification.request.content.userInfo)
            )
        }
    }

    /// Removes delivered notifications (module-local ids) from Notification Center.
    public func removeDelivered(ids localIDs: [String]) {
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: localIDs.map(qualifiedID))
    }

    /// Declares the notification categories (action buttons) of this module.
    /// Categories are app-wide in iOS; the hub merges every module's set, so call
    /// this with the module's complete list. Pass the category id to `schedule`.
    public func setCategories(_ categories: [NotificationCategory]) async {
        await NotificationCategoryRegistry.shared.set(categories, for: self)
    }

    /// `userInfo` reduced to its string keys and values, as modules receive it.
    public static func stringPayload(_ userInfo: [AnyHashable: Any]) -> [String: String] {
        var payload: [String: String] = [:]
        for (key, value) in userInfo {
            if let key = key as? String, let value = value as? String {
                payload[key] = value
            }
        }
        return payload
    }

    static func makeTrigger(_ trigger: Trigger) -> UNNotificationTrigger {
        switch trigger {
        case .after(let seconds):
            UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        case .calendar(let components, let repeats):
            UNCalendarNotificationTrigger(dateMatching: components, repeats: repeats)
        }
    }
}

/// A module notification still shown in Notification Center.
public struct DeliveredNotification: Sendable, Equatable {
    /// Module-local id passed to `schedule`.
    public var id: String
    public var date: Date
    public var userInfo: [String: String]

    public init(id: String, date: Date, userInfo: [String: String]) {
        self.id = id
        self.date = date
        self.userInfo = userInfo
    }
}

/// A button shown under a notification.
public struct NotificationAction: Sendable, Equatable {
    /// Module-local id, delivered in the payload under `ModuleNotifier.actionKey`.
    public var id: String
    public var title: String
    /// Brings the app to the foreground. Without it the action runs in the background.
    public var opensApp: Bool
    public var isDestructive: Bool

    public init(id: String, title: String, opensApp: Bool = false, isDestructive: Bool = false) {
        self.id = id
        self.title = title
        self.opensApp = opensApp
        self.isDestructive = isDestructive
    }
}

/// A set of action buttons that notifications opt into via `schedule(category:)`.
public struct NotificationCategory: Sendable, Equatable {
    public var id: String
    public var actions: [NotificationAction]

    public init(id: String, actions: [NotificationAction]) {
        self.id = id
        self.actions = actions
    }
}

/// Merges the categories of all modules into the single app-wide set iOS keeps.
actor NotificationCategoryRegistry {
    static let shared = NotificationCategoryRegistry()

    private var categoriesByModule: [String: [NotificationCategory]] = [:]
    private var notifiers: [String: ModuleNotifier] = [:]

    func set(_ categories: [NotificationCategory], for notifier: ModuleNotifier) {
        categoriesByModule[notifier.moduleID] = categories
        notifiers[notifier.moduleID] = notifier
        var all = Set<UNNotificationCategory>()
        for (moduleID, categories) in categoriesByModule {
            guard let notifier = notifiers[moduleID] else { continue }
            for category in categories {
                all.insert(Self.makeCategory(category, notifier: notifier))
            }
        }
        UNUserNotificationCenter.current().setNotificationCategories(all)
    }

    static func makeCategory(_ category: NotificationCategory, notifier: ModuleNotifier) -> UNNotificationCategory {
        let actions = category.actions.map { action in
            var options: UNNotificationActionOptions = []
            if action.opensApp { options.insert(.foreground) }
            if action.isDestructive { options.insert(.destructive) }
            return UNNotificationAction(identifier: notifier.qualifiedID(action.id), title: action.title, options: options)
        }
        return UNNotificationCategory(identifier: notifier.qualifiedID(category.id), actions: actions, intentIdentifiers: [])
    }
}
