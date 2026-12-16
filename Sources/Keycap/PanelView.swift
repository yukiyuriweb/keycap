import AppKit
import SwiftUI

struct PanelView: View {
    @ObservedObject var store: RemapStore
    @State private var isAdding = false
    @State private var newSource: KeyDefinition = .rightOption
    @State private var newDestination: KeyDefinition = .leftArrow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            rulesCard

            if isAdding {
                addRuleCard
            }

            if let error = store.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            footer
        }
        .padding(14)
        .frame(width: 340)
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Keycap")
                    .font(.headline)
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("Enabled", isOn: $store.isEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
        }
    }

    private var statusText: String {
        if !store.isEnabled {
            return String(localized: "Paused")
        }
        let count = store.activeRuleCount
        if count == 0 {
            return String(localized: "No active mappings")
        }
        return String(localized: "Active (\(count))")
    }

    private var rulesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Mappings")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    withAnimation(.snappy(duration: 0.18)) {
                        isAdding.toggle()
                    }
                } label: {
                    Image(systemName: isAdding ? "xmark" : "plus")
                }
                .buttonStyle(.borderless)
                .help(String(localized: "Add Mapping"))
            }

            if store.rules.isEmpty {
                HStack {
                    Text("No mappings configured")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore Default") {
                        store.resetToDefault()
                    }
                    .controlSize(.small)
                }
                .padding(.vertical, 6)
            } else {
                ForEach(store.rules) { rule in
                    ruleRow(rule)
                }
            }
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func ruleRow(_ rule: KeyMappingRule) -> some View {
        HStack(spacing: 8) {
            Toggle(
                "",
                isOn: Binding(
                    get: { rule.isEnabled },
                    set: { _ in store.toggleRule(id: rule.id) }
                )
            )
            .labelsHidden()
            .toggleStyle(.checkbox)
            .disabled(!store.isEnabled)

            keyPill(rule.sourceKey.displayLabel)
            Image(systemName: "arrow.right")
                .font(.caption)
                .foregroundStyle(.secondary)
            keyPill(rule.destinationKey.displayLabel)

            Spacer(minLength: 0)

            Button(role: .destructive) {
                store.removeRule(id: rule.id)
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .help(String(localized: "Remove"))
        }
        .opacity(store.isEnabled && rule.isEnabled ? 1.0 : 0.5)
    }

    private func keyPill(_ label: String) -> some View {
        Text(label)
            .font(.callout.weight(.medium))
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private var addRuleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Add Mapping")
                .font(.subheadline.weight(.medium))

            HStack(spacing: 8) {
                Picker("From", selection: $newSource) {
                    ForEach(KeyDefinition.all) { key in
                        Text(key.displayLabel).tag(key)
                    }
                }
                .labelsHidden()

                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker("To", selection: $newDestination) {
                    ForEach(KeyDefinition.all) { key in
                        Text(key.displayLabel).tag(key)
                    }
                }
                .labelsHidden()
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    withAnimation(.snappy(duration: 0.18)) {
                        isAdding = false
                    }
                }
                .controlSize(.small)

                Button("Add") {
                    store.addRule(source: newSource, destination: newDestination)
                    withAnimation(.snappy(duration: 0.18)) {
                        isAdding = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(newSource == newDestination)
            }
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var footer: some View {
        VStack(spacing: 8) {
            HStack {
                Toggle(
                    "Launch at Login",
                    isOn: Binding(
                        get: { store.launchAtLogin },
                        set: { store.setLaunchAtLogin($0) }
                    )
                )
                .font(.callout)
                Spacer()
            }

            Divider()

            HStack {
                Button("Reapply") {
                    store.applyCurrentState()
                }
                .buttonStyle(.borderless)
                .font(.callout)
                .disabled(!store.isEnabled)

                Spacer()

                Button("Quit Keycap") {
                    store.clearOnQuit()
                    NSApp.terminate(nil)
                }
                .buttonStyle(.borderless)
                .font(.callout)
                .foregroundStyle(.secondary)
            }
        }
    }
}
