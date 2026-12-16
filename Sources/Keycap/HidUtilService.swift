import Foundation

protocol KeyMappingApplier: Sendable {
    func apply(rules: [KeyMappingRule]) throws
}

enum HidUtilError: LocalizedError {
    case executionFailed(status: Int32, stderr: String)
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .executionFailed(let status, let stderr):
            let trimmed = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return "hidutil exited with status \(status)"
            }
            return "hidutil failed (\(status)): \(trimmed)"
        case .encodingFailed:
            return "Failed to encode UserKeyMapping payload"
        }
    }
}

struct HidUtilService: KeyMappingApplier {
    static func payloadJSON(for rules: [KeyMappingRule]) throws -> String {
        let entries: [[String: UInt64]] = rules
            .filter(\.isEnabled)
            .map { rule in
                [
                    "HIDKeyboardModifierMappingSrc": rule.sourceUsage,
                    "HIDKeyboardModifierMappingDst": rule.destinationUsage,
                ]
            }
        let payload: [String: Any] = ["UserKeyMapping": entries]
        let data = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        guard let json = String(data: data, encoding: .utf8) else {
            throw HidUtilError.encodingFailed
        }
        return json
    }

    func apply(rules: [KeyMappingRule]) throws {
        let json = try Self.payloadJSON(for: rules)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        process.arguments = ["property", "--set", json]

        let errorPipe = Pipe()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let stderr = String(data: errorData, encoding: .utf8) ?? ""
            throw HidUtilError.executionFailed(status: process.terminationStatus, stderr: stderr)
        }
    }
}
