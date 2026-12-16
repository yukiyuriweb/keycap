import Foundation
import ServiceManagement

@MainActor
final class RemapStore: ObservableObject {
    @Published var isEnabled: Bool {
        didSet {
            defaults.set(isEnabled, forKey: Self.enabledKey)
            applyCurrentState()
        }
    }

    @Published var rules: [KeyMappingRule] {
        didSet {
            saveRules()
            applyCurrentState()
        }
    }

    @Published private(set) var lastAppliedAt: Date?
    @Published private(set) var lastError: String?
    @Published var launchAtLogin: Bool = false

    private static let enabledKey = "keycap.isEnabled"
    private static let rulesKey = "keycap.rules"

    private let defaults: UserDefaults
    private let applier: any KeyMappingApplier
    private var deviceObserver: DeviceObserver?
    private var hasClearedOnQuit = false

    init(
        defaults: UserDefaults = .standard,
        applier: any KeyMappingApplier = HidUtilService(),
        observeDevices: Bool = true
    ) {
        self.defaults = defaults
        self.applier = applier

        if defaults.object(forKey: Self.enabledKey) == nil {
            self.isEnabled = true
        } else {
            self.isEnabled = defaults.bool(forKey: Self.enabledKey)
        }

        if let data = defaults.data(forKey: Self.rulesKey),
           let decoded = try? JSONDecoder().decode([KeyMappingRule].self, from: data)
        {
            self.rules = decoded
        } else {
            self.rules = [.defaultRule]
        }

        self.launchAtLogin = SMAppService.mainApp.status == .enabled

        applyCurrentState()

        if observeDevices {
            let observer = DeviceObserver { [weak self] in
                self?.reapplyIfEnabled()
            }
            observer.start()
            self.deviceObserver = observer
        }
    }

    var activeRuleCount: Int {
        guard isEnabled else { return 0 }
        return rules.filter(\.isEnabled).count
    }

    func applyCurrentState() {
        let effectiveRules = isEnabled ? rules : []
        do {
            try applier.apply(rules: effectiveRules)
            lastError = nil
            lastAppliedAt = Date()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func reapplyIfEnabled() {
        guard isEnabled else { return }
        applyCurrentState()
    }

    func clearOnQuit() {
        guard !hasClearedOnQuit else { return }
        hasClearedOnQuit = true
        deviceObserver?.stop()
        try? applier.apply(rules: [])
    }

    func addRule(source: KeyDefinition, destination: KeyDefinition) {
        guard source.usage != destination.usage else { return }
        if let index = rules.firstIndex(where: { $0.sourceUsage == source.usage }) {
            rules[index].destinationUsage = destination.usage
            rules[index].isEnabled = true
            return
        }
        let rule = KeyMappingRule(
            sourceUsage: source.usage,
            destinationUsage: destination.usage,
            isEnabled: true
        )
        rules.append(rule)
    }

    func toggleRule(id: UUID) {
        guard let index = rules.firstIndex(where: { $0.id == id }) else { return }
        rules[index].isEnabled.toggle()
    }

    func removeRule(id: UUID) {
        rules.removeAll { $0.id == id }
    }

    func resetToDefault() {
        rules = [.defaultRule]
        isEnabled = true
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
            lastError = nil
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            lastError = error.localizedDescription
        }
    }

    private func saveRules() {
        if let data = try? JSONEncoder().encode(rules) {
            defaults.set(data, forKey: Self.rulesKey)
        }
    }
}
