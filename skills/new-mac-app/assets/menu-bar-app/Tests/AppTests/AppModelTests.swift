import Foundation
import Testing

@MainActor
struct AppModelTests {
    @Test func remembersWhetherItIsOn() {
        let defaults = MemoryDefaults()
        AppModel(defaults: defaults).isOn = true
        #expect(AppModel(defaults: defaults).isOn)
    }
}

/// Settings that never reach the disk, so tests leave nothing behind and can run side by side.
final class MemoryDefaults: UserDefaults {
    private var values: [String: Any] = [:]

    override func object(forKey key: String) -> Any? { values[key] }
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
    override func removeObject(forKey key: String) { values[key] = nil }
}
