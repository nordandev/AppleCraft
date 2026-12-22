// Made by Nordan
import Foundation

/// The user's own values in the macOS preferences database.
enum Preferences {
    /// The domain shared by all apps.
    static let global = "NSGlobalDomain"

    private static func application(_ domain: String) -> CFString {
        domain == global ? kCFPreferencesAnyApplication : domain as CFString
    }

    static func read(_ domain: String, _ key: String) -> Any? {
        CFPreferencesCopyValue(key as CFString, application(domain), kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    /// `nil` removes the key, and macOS goes back to its own default.
    static func write(_ domain: String, _ key: String, _ value: Any?) throws {
        let app = application(domain)
        CFPreferencesSetValue(key as CFString, value as CFPropertyList?, app, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        guard CFPreferencesSynchronize(app, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else {
            throw Problem("macOS did not save \(key) in \(domain)")
        }
    }

    /// macOS reads 1, true and "YES" the same way, so they compare as equal.
    static func same(_ a: Any?, _ b: Any?) -> Bool {
        switch (a, b) {
        case (nil, nil): return true
        case let (a?, b?):
            if let x = number(a), let y = number(b) { return abs(x - y) < 0.0001 }
            return (a as AnyObject).isEqual(b)
        default: return false
        }
    }

    private static func number(_ value: Any) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        switch value as? String {
        case "YES", "true": return 1
        case "NO", "false": return 0
        case let text?: return Double(text)
        case nil: return nil
        }
    }

    /// A value as the window shows it.
    static func text(_ value: Any?) -> String {
        guard let value else { return "not set" }
        if CFGetTypeID(value as CFTypeRef) == CFBooleanGetTypeID() { return (value as? Bool) == true ? "true" : "false" }
        return "\(value)"
    }
}
