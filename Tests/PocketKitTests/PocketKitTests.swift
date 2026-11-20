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
        #expect(ModulePermission.allCases.count == 14)
    }
}
