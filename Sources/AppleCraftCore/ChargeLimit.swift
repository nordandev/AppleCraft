// Made by Nordan
import Foundation
import ObjectiveC

/// The charge limit macOS keeps in Battery settings. AppleCraft reaches it
/// through Apple's private PowerUI framework and never talks to the SMC.
public enum ChargeLimit {
    public struct State: Equatable, Sendable {
        /// Percent. 100 means no limit.
        public let limit: Int
        /// The limits macOS offers, lowest first.
        public let choices: [Int]
    }

    private typealias Make = @convention(c) (AnyObject, Selector, NSString) -> AnyObject?
    private typealias Get = @convention(c) (AnyObject, Selector, UnsafeMutablePointer<NSError?>) -> UInt8
    private typealias List = @convention(c) (AnyObject, Selector, UnsafeMutablePointer<NSError?>) -> AnyObject?
    private typealias Put = @convention(c) (AnyObject, Selector, UInt8, UnsafeMutablePointer<NSError?>) -> Bool

    /// A method of the client, only when it has the signature AppleCraft expects.
    private static func method<T>(_ object: AnyObject, _ name: String, _ types: String, as: T.Type) throws -> T {
        guard let method = class_getInstanceMethod(object_getClass(object), NSSelectorFromString(name)),
              let encoding = method_getTypeEncoding(method), String(cString: encoding) == types else {
            throw Problem("This version of macOS changed its charge limit, so AppleCraft leaves it alone.")
        }
        return unsafeBitCast(method_getImplementation(method), to: T.self)
    }

    private static func client() throws -> AnyObject {
        guard dlopen("/System/Library/PrivateFrameworks/PowerUI.framework/PowerUI", RTLD_NOW) != nil,
              let type = NSClassFromString("PowerUISmartChargeClient") as? NSObject.Type,
              let blank = type.perform(NSSelectorFromString("alloc"))?.takeUnretainedValue() else {
            throw Problem("This Mac has no charge limit.")
        }
        let make = try method(blank, "initWithClientName:", "@24@0:8@16", as: Make.self)
        guard let client = make(blank, NSSelectorFromString("initWithClientName:"), "AppleCraft") else {
            throw Problem("macOS did not open its charge limit.")
        }
        return client
    }

    /// Blocks while macOS answers.
    public static func read() throws -> State {
        let client = try client()
        let get = try method(client, "getMCLLimitWithError:", "C24@0:8^@16", as: Get.self)
        let list = try method(client, "availableChargeLimitsWithError:", "@24@0:8^@16", as: List.self)
        var error: NSError?
        let limit = Int(get(client, NSSelectorFromString("getMCLLimitWithError:"), &error))
        if let error { throw Problem("macOS did not report the charge limit. \(error.localizedDescription)") }
        let offered = (list(client, NSSelectorFromString("availableChargeLimitsWithError:"), &error) as? [NSNumber])?.map(\.intValue) ?? []
        let choices = offered.isEmpty ? Array(stride(from: 80, through: 100, by: 5)) : offered.sorted()
        return State(limit: limit, choices: choices)
    }

    /// Sets the limit and reads it back.
    public static func set(_ limit: Int) throws {
        guard try read().choices.contains(limit) else { throw Problem("macOS does not offer a limit of \(limit)%.") }
        let client = try client()
        let put = try method(client, "setMCLLimit:error:", "B28@0:8C16^@20", as: Put.self)
        var error: NSError?
        guard put(client, NSSelectorFromString("setMCLLimit:error:"), UInt8(limit), &error) else {
            throw Problem("macOS did not change the charge limit. \(error?.localizedDescription ?? "")")
        }
        guard try read().limit == limit else { throw Problem("macOS did not keep the charge limit of \(limit)%.") }
    }
}
