import Foundation

/// A deep link into a module: which module to open and, optionally, which screen
/// inside it. The hub builds and parses links; modules only see the `route`.
///
/// URL form: `pockethub://<moduleID>/<route>`, e.g. `pockethub://twenty/break` or
/// `pockethub://lexi-reader/book/aesop`. An empty route opens the module's first screen.
/// The same links open from notifications, Safari or Shortcuts.
public struct ModuleLink: Hashable, Sendable {
    /// URL scheme registered by the hub (`pocket://` belongs to another app).
    public static let scheme = "pockethub"

    public var moduleID: String
    /// Module-local path without leading or trailing slashes; "" means the root screen.
    public var route: String

    public init(moduleID: String, route: String = "") {
        self.moduleID = moduleID
        self.route = Self.normalize(route)
    }

    /// Parses a `pockethub://` URL; nil for any other URL (files, web links).
    public init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme,
              let host = url.host(percentEncoded: false), !host.isEmpty else { return nil }
        self.init(moduleID: host.lowercased(), route: url.path(percentEncoded: false))
    }

    /// Parses the string form stored in a notification payload.
    public init?(string: String) {
        guard let url = URL(string: string) else { return nil }
        self.init(url: url)
    }

    public var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = moduleID
        components.path = route.isEmpty ? "" : "/" + route
        return components.url ?? URL(string: "\(Self.scheme)://\(moduleID)")!
    }

    static func normalize(_ route: String) -> String {
        route.trimmingCharacters(in: CharacterSet(charactersIn: "/").union(.whitespacesAndNewlines))
    }
}
