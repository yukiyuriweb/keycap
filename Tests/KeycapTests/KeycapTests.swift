import Foundation
import Testing
@testable import Keycap

private final class MockApplier: KeyMappingApplier, @unchecked Sendable {
    var appliedHistory: [[KeyMappingRule]] = []

    func apply(rules: [KeyMappingRule]) throws {
        appliedHistory.append(rules)
    }
}

@Suite("Keycap")
struct KeycapTests {
    @Test("payloadJSON includes only enabled rules with expected HID usage codes")
    func payloadJSON() throws {
        let enabled = KeyMappingRule.defaultRule
        let disabled = KeyMappingRule(
            sourceUsage: KeyDefinition.leftArrow.usage,
            destinationUsage: KeyDefinition.rightOption.usage,
            isEnabled: false
        )

        let json = try HidUtilService.payloadJSON(for: [enabled, disabled])
        let data = try #require(json.data(using: .utf8))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: [[String: UInt64]]])
        let mappings = try #require(object["UserKeyMapping"])

        #expect(mappings.count == 1)
        #expect(mappings[0]["HIDKeyboardModifierMappingSrc"] == 0x7000000E6)
        #expect(mappings[0]["HIDKeyboardModifierMappingDst"] == 0x700000050)
    }

    @Test("payloadJSON produces empty UserKeyMapping array when no rules are active")
    func emptyPayloadJSON() throws {
        let json = try HidUtilService.payloadJSON(for: [])
        #expect(json == #"{"UserKeyMapping":[]}"#)
    }

    @Test("RemapStore applies default rule on init, toggles, edits, and clears on quit")
    @MainActor
    func storeLifecycle() {
        let suiteName = "local.keycap.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let mock = MockApplier()
        let store = RemapStore(defaults: defaults, applier: mock, observeDevices: false)

        #expect(store.isEnabled == true)
        #expect(store.rules.count == 1)
        #expect(store.rules[0].sourceUsage == KeyDefinition.rightOption.usage)
        #expect(store.rules[0].destinationUsage == KeyDefinition.leftArrow.usage)
        #expect(mock.appliedHistory.last?.count == 1)

        // Pause
        store.isEnabled = false
        #expect(store.activeRuleCount == 0)
        #expect(mock.appliedHistory.last?.isEmpty == true)

        // Resume
        store.isEnabled = true
        #expect(store.activeRuleCount == 1)
        #expect(mock.appliedHistory.last?.count == 1)

        // Add another rule
        let capsLock = KeyDefinition.lookup(0x700000039)
        let escape = KeyDefinition.lookup(0x700000029)
        store.addRule(source: capsLock, destination: escape)
        #expect(store.rules.count == 2)
        #expect(store.activeRuleCount == 2)
        #expect(mock.appliedHistory.last?.count == 2)

        // Clear on quit is idempotent
        store.clearOnQuit()
        let countAfterFirstClear = mock.appliedHistory.count
        #expect(mock.appliedHistory.last?.isEmpty == true)
        store.clearOnQuit()
        #expect(mock.appliedHistory.count == countAfterFirstClear)
    }

    @Test("RemapStore preserves empty rules across restarts and prevents duplicate or self mappings")
    @MainActor
    func emptyPersistenceAndDeduplication() {
        let suiteName = "local.keycap.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let mock = MockApplier()
        let store = RemapStore(defaults: defaults, applier: mock, observeDevices: false)

        // Ignore self-mapping
        store.addRule(source: .rightOption, destination: .rightOption)
        #expect(store.rules.count == 1)

        // Updating an existing source key replaces its destination instead of duplicating
        let rightArrow = KeyDefinition.lookup(0x70000004F)
        store.addRule(source: .rightOption, destination: rightArrow)
        #expect(store.rules.count == 1)
        #expect(store.rules[0].destinationUsage == rightArrow.usage)

        // Removing all rules persists an empty list across restarts
        store.removeRule(id: store.rules[0].id)
        #expect(store.rules.isEmpty)

        let restarted = RemapStore(defaults: defaults, applier: mock, observeDevices: false)
        #expect(restarted.rules.isEmpty)
        #expect(restarted.activeRuleCount == 0)
    }
}
