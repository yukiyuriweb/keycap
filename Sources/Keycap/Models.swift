import Foundation

struct KeyDefinition: Identifiable, Hashable, Codable, Sendable {
    let usage: UInt64
    let name: String
    let symbol: String

    var id: UInt64 { usage }

    var displayLabel: String {
        if symbol.isEmpty {
            return name
        }
        return "\(symbol) \(name)"
    }

    static let rightOption = KeyDefinition(usage: 0x7000000E6, name: "Right Option", symbol: "⌥")
    static let leftArrow = KeyDefinition(usage: 0x700000050, name: "Left Arrow", symbol: "←")

    static let all: [KeyDefinition] = [
        // Modifiers
        KeyDefinition(usage: 0x7000000E6, name: "Right Option", symbol: "⌥"),
        KeyDefinition(usage: 0x7000000E2, name: "Left Option", symbol: "⌥"),
        KeyDefinition(usage: 0x7000000E7, name: "Right Command", symbol: "⌘"),
        KeyDefinition(usage: 0x7000000E3, name: "Left Command", symbol: "⌘"),
        KeyDefinition(usage: 0x7000000E4, name: "Right Control", symbol: "⌃"),
        KeyDefinition(usage: 0x7000000E0, name: "Left Control", symbol: "⌃"),
        KeyDefinition(usage: 0x7000000E5, name: "Right Shift", symbol: "⇧"),
        KeyDefinition(usage: 0x7000000E1, name: "Left Shift", symbol: "⇧"),
        KeyDefinition(usage: 0x700000039, name: "Caps Lock", symbol: "⇪"),
        // Arrows
        KeyDefinition(usage: 0x700000050, name: "Left Arrow", symbol: "←"),
        KeyDefinition(usage: 0x70000004F, name: "Right Arrow", symbol: "→"),
        KeyDefinition(usage: 0x700000052, name: "Up Arrow", symbol: "↑"),
        KeyDefinition(usage: 0x700000051, name: "Down Arrow", symbol: "↓"),
        // Common keys
        KeyDefinition(usage: 0x700000029, name: "Escape", symbol: "⎋"),
        KeyDefinition(usage: 0x700000028, name: "Return", symbol: "↩"),
        KeyDefinition(usage: 0x70000002A, name: "Delete", symbol: "⌫"),
        KeyDefinition(usage: 0x70000004C, name: "Forward Delete", symbol: "⌦"),
        KeyDefinition(usage: 0x70000002B, name: "Tab", symbol: "⇥"),
        KeyDefinition(usage: 0x70000002C, name: "Space", symbol: "␣"),
        // JIS keys
        KeyDefinition(usage: 0x700000091, name: "Eisu", symbol: ""),
        KeyDefinition(usage: 0x700000090, name: "Kana", symbol: ""),
    ]

    static func lookup(_ usage: UInt64) -> KeyDefinition {
        all.first { $0.usage == usage } ?? KeyDefinition(
            usage: usage,
            name: String(format: "0x%llX", usage),
            symbol: ""
        )
    }
}

struct KeyMappingRule: Identifiable, Hashable, Codable, Sendable {
    var id: UUID = UUID()
    var sourceUsage: UInt64
    var destinationUsage: UInt64
    var isEnabled: Bool = true

    var sourceKey: KeyDefinition { KeyDefinition.lookup(sourceUsage) }
    var destinationKey: KeyDefinition { KeyDefinition.lookup(destinationUsage) }

    static let defaultRule = KeyMappingRule(
        sourceUsage: KeyDefinition.rightOption.usage,
        destinationUsage: KeyDefinition.leftArrow.usage,
        isEnabled: true
    )
}
