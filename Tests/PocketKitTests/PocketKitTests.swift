import Foundation
import Testing
@testable import PocketKit

@Suite struct PocketKitTests {
    @Test func contractVersionMatchesRepositoryFile() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appendingPathComponent("CONTRACT_VERSION"), encoding: .utf8)
        #expect(Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) == PocketContract.version)
    }

    @Test func notifierScopesIdentifiers() {
        let notifier = ModuleNotifier(moduleID: "demo")
        #expect(notifier.qualifiedID("daily") == "demo.daily")
        #expect(notifier.localID(from: "demo.daily") == "daily")
        #expect(notifier.localID(from: "demo2.daily") == nil)
        #expect(notifier.localID(from: "other.demo.daily") == nil)
    }

    @Test func settingsRegisterDefaults() throws {
        let suite = "pocket.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let settings: [ModuleSetting] = [
            .toggle("enabled", title: "Enabled", default: true),
            .stepper("minutes", title: "Minutes", range: 1...60, default: 20),
            .choice("mode", title: "Mode", options: [.init(value: "a", title: "A")], default: "a"),
            .text("name", title: "Name", default: "x"),
        ]
        settings.registerDefaults(in: defaults)
        #expect(defaults.bool(forKey: "enabled"))
        #expect(defaults.integer(forKey: "minutes") == 20)
        #expect(defaults.string(forKey: "mode") == "a")

        defaults.set(5, forKey: "minutes")
        settings.registerDefaults(in: defaults)
        #expect(defaults.integer(forKey: "minutes") == 5)
    }

    @MainActor @Test func notificationTapIsBufferedUntilHandlerIsSet() {
        let context = ModuleContext.preview(moduleID: "buffer")
        context.deliverNotificationTap(["item": "42"])
        var received: [String: String]?
        context.onNotificationTap { received = $0 }
        #expect(received?["item"] == "42")
    }

    @Test func permissionRawValuesAreStable() {
        // Raw values are used in pocket-module.json and by tools/pocket.py in the hub.
        #expect(ModulePermission(rawValue: "notifications") == .notifications)
        #expect(ModulePermission(rawValue: "photosAdd") == .photosAdd)
        #expect(ModulePermission.allCases.count == 15)
    }

    @Test func categoriesAndActionsAreScopedToModule() {
        let notifier = ModuleNotifier(moduleID: "twenty")
        let category = NotificationCategory(id: "break", actions: [
            NotificationAction(id: "done", title: "Done"),
            NotificationAction(id: "start", title: "Start", opensApp: true),
        ])
        let made = NotificationCategoryRegistry.makeCategory(category, notifier: notifier)
        #expect(made.identifier == "twenty.break")
        #expect(made.actions.map(\.identifier) == ["twenty.done", "twenty.start"])
        #expect(made.actions[1].options.contains(.foreground))
        #expect(!made.actions[0].options.contains(.foreground))
    }

    @Test func stringPayloadDropsNonStrings() {
        let payload = ModuleNotifier.stringPayload(["a": "1", "b": 2, 3: "c"])
        #expect(payload == ["a": "1"])
    }

    @MainActor @Test func notificationResponsesAreBufferedUntilHandlerIsSet() {
        let context = ModuleContext.preview(moduleID: "buffer")
        context.deliverNotificationTap(["n": "1"])
        context.deliverNotificationTap(["n": "2"])
        var received: [String] = []
        context.onNotificationTap { received.append($0["n"] ?? "") }
        context.deliverNotificationTap(["n": "3"])
        #expect(received == ["1", "2", "3"])
    }

    @MainActor @Test func refreshRunsRegisteredHandler() async {
        let context = ModuleContext.preview(moduleID: "refresh")
        await context.performRefresh() // no handler: no-op
        var count = 0
        context.onRefresh { count += 1 }
        await context.performRefresh()
        await context.performRefresh()
        #expect(count == 2)
    }

    @MainActor @Test func openedFilesAreBufferedUntilHandlerIsSet() {
        let context = ModuleContext.preview(moduleID: "files")
        let url = URL(fileURLWithPath: "/tmp/a.puzzlemate")
        context.deliverOpenFile(url)
        var received: [URL] = []
        context.onOpenFile { received.append($0) }
        #expect(received == [url])
    }

    @Test func linksRoundTrip() throws {
        let link = ModuleLink(moduleID: "lexi-reader", route: "/book/aesop/")
        #expect(link.route == "book/aesop")
        #expect(link.url.absoluteString == "pockethub://lexi-reader/book/aesop")
        #expect(ModuleLink(url: link.url) == link)
        #expect(ModuleLink(string: "pockethub://twenty")?.route == "")
        #expect(ModuleLink(string: "POCKETHUB://Twenty/break")?.moduleID == "twenty")
        #expect(ModuleLink(url: URL(fileURLWithPath: "/tmp/a.lexibook")) == nil)
        #expect(ModuleLink(string: "https://example.com/x") == nil)
        #expect(ModuleLink(moduleID: "twenty").url.absoluteString == "pockethub://twenty")
    }

    @Test func notificationContentIsBrandedAndGroupedByModule() throws {
        let notifier = ModuleNotifier(moduleID: "twenty", moduleName: "20·20·20")
        let content = notifier.makeContent(title: "Eye break", body: "Look 6 m away",
                                           route: "break", userInfo: ["kind": "eye"], category: "break")
        #expect(content.title == "20·20·20")
        #expect(content.subtitle == "Eye break")
        #expect(content.body == "Look 6 m away")
        #expect(content.threadIdentifier == "twenty")
        #expect(content.categoryIdentifier == "twenty.break")
        let payload = ModuleNotifier.stringPayload(content.userInfo)
        #expect(payload[ModuleNotifier.moduleKey] == "twenty")
        #expect(payload[ModuleNotifier.linkKey] == "pockethub://twenty/break")
        #expect(payload["kind"] == "eye")
    }

    @Test func notificationWithoutRouteLinksToModuleRoot() {
        let notifier = ModuleNotifier(moduleID: "demo")
        let content = notifier.makeContent(title: "", body: "Hi", route: nil, userInfo: [:], category: nil)
        #expect(content.title == "demo") // falls back to the id when the hub gave no name
        #expect(content.subtitle.isEmpty)
        #expect(ModuleNotifier.stringPayload(content.userInfo)[ModuleNotifier.linkKey] == "pockethub://demo")
    }

    @Test func iconAttachmentNeedsAnExistingFile() throws {
        #expect(ModuleNotifier(moduleID: "a").makeIconAttachment() == nil)
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("missing-\(UUID()).png")
        #expect(ModuleNotifier(moduleID: "a", iconFileURL: missing).makeIconAttachment() == nil)
    }

    @MainActor @Test func contextPassesNameAndIconToNotifier() {
        let icon = URL(fileURLWithPath: "/tmp/icon.png")
        let context = ModuleContext(moduleID: "twenty", defaults: .standard,
                                    storageDirectory: URL(fileURLWithPath: "/tmp/x"),
                                    moduleName: "20·20·20", iconFileURL: icon)
        #expect(context.moduleName == "20·20·20")
        #expect(context.notifier.moduleName == "20·20·20")
        #expect(context.notifier.iconFileURL == icon)
        #expect(context.link(to: "history").absoluteString == "pockethub://twenty/history")
    }

    @MainActor @Test func latestRouteIsBufferedUntilHandlerIsSet() {
        let context = ModuleContext.preview(moduleID: "routes")
        context.deliverRoute("history")
        context.deliverRoute("break")
        var received: [String] = []
        context.onOpenRoute { received.append($0) }
        #expect(received == ["break"])
        context.deliverRoute("")
        #expect(received == ["break", ""])
    }
}
