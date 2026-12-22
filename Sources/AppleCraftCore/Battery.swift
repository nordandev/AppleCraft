// Made by Nordan
import Foundation
import IOKit

/// Battery readings from the power driver. AppleCraft only reads them.
public struct Battery: Equatable, Sendable {
    public let charge: Int
    public let cycles: Int
    /// Full charge capacity now and when new, in mAh.
    public let capacity: Int
    public let design: Int
    /// `nil` when macOS does not report it.
    public let celsius: Double?
    /// Above zero while charging, below zero while discharging.
    public let watts: Double
    public let pluggedIn: Bool
    public let charging: Bool

    public var health: Double? { design > 0 && capacity > 0 ? Double(capacity) / Double(design) : nil }

    init?(_ info: [String: Any]) {
        // Newer versions of macOS keep some readings only in BatteryData.
        let data = info["BatteryData"] as? [String: Any] ?? [:]
        func number(_ key: String) -> Int? { ((info[key] ?? data[key]) as? NSNumber).map { Int(truncating: $0) } }
        guard let charge = number("CurrentCapacity"), let design = number("DesignCapacity") else { return nil }
        self.charge = charge
        self.design = design
        cycles = number("CycleCount") ?? 0
        capacity = number("AppleRawMaxCapacity") ?? number("NominalChargeCapacity") ?? 0
        celsius = number("Temperature").map { Double($0) / 100 }
        watts = Double(number("Voltage") ?? 0) * Double(number("Amperage") ?? 0) / 1_000_000
        pluggedIn = info["ExternalConnected"] as? Bool ?? false
        charging = info["IsCharging"] as? Bool ?? false
    }

    /// `nil` on a Mac without a battery.
    public static func read() -> Battery? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let info = properties?.takeRetainedValue() as? [String: Any] else { return nil }
        return Battery(info)
    }
}
