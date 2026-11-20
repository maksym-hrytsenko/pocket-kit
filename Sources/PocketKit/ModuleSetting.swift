import Foundation

/// A declarative setting rendered by the hub in the module settings screen.
///
/// The module reads values from `ModuleContext.defaults` (for example with
/// `@AppStorage(key, store: context.defaults)`); the hub registers the defaults
/// declared here before the module is opened, so both sides always agree.
public struct ModuleSetting: Identifiable, Sendable {
    public enum Kind: Sendable {
        case toggle(defaultValue: Bool)
        case stepper(range: ClosedRange<Int>, step: Int, defaultValue: Int, valueLabel: @Sendable (Int) -> String)
        case choice(options: [Option], defaultValue: String)
        case text(defaultValue: String, placeholder: String)
    }

    public struct Option: Hashable, Sendable {
        public var value: String
        public var title: String

        public init(value: String, title: String) {
            self.value = value
            self.title = title
        }
    }

    public var key: String
    public var title: String
    /// Optional localized hint shown under the control.
    public var footer: String?
    public var kind: Kind

    public var id: String { key }

    public init(key: String, title: String, footer: String? = nil, kind: Kind) {
        self.key = key
        self.title = title
        self.footer = footer
        self.kind = kind
    }

    public static func toggle(_ key: String, title: String, footer: String? = nil, default value: Bool) -> ModuleSetting {
        ModuleSetting(key: key, title: title, footer: footer, kind: .toggle(defaultValue: value))
    }

    public static func stepper(
        _ key: String,
        title: String,
        footer: String? = nil,
        range: ClosedRange<Int>,
        step: Int = 1,
        default value: Int,
        valueLabel: @escaping @Sendable (Int) -> String = { "\($0)" }
    ) -> ModuleSetting {
        ModuleSetting(key: key, title: title, footer: footer,
                      kind: .stepper(range: range, step: step, defaultValue: value, valueLabel: valueLabel))
    }

    public static func choice(_ key: String, title: String, footer: String? = nil, options: [Option], default value: String) -> ModuleSetting {
        ModuleSetting(key: key, title: title, footer: footer, kind: .choice(options: options, defaultValue: value))
    }

    public static func text(_ key: String, title: String, footer: String? = nil, placeholder: String = "", default value: String = "") -> ModuleSetting {
        ModuleSetting(key: key, title: title, footer: footer, kind: .text(defaultValue: value, placeholder: placeholder))
    }

    /// The default value in the form `UserDefaults.register(defaults:)` expects.
    public var defaultValue: Any {
        switch kind {
        case .toggle(let value): value
        case .stepper(_, _, let value, _): value
        case .choice(_, let value): value
        case .text(let value, _): value
        }
    }
}

public extension Array where Element == ModuleSetting {
    /// Registers every declared default in `defaults` (does not overwrite stored values).
    func registerDefaults(in defaults: UserDefaults) {
        defaults.register(defaults: Dictionary(uniqueKeysWithValues: map { ($0.key, $0.defaultValue) }))
    }
}
