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
        userInfo: [String: String] = [:]
    ) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.threadIdentifier = moduleID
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

    static func makeTrigger(_ trigger: Trigger) -> UNNotificationTrigger {
        switch trigger {
        case .after(let seconds):
            UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        case .calendar(let components, let repeats):
            UNCalendarNotificationTrigger(dateMatching: components, repeats: repeats)
        }
    }
}
