import SwiftUI

public struct ToggleBoardView: View {
    @ObservedObject private var viewModel: ToggleBoardViewModel

    private let columns = [
        GridItem(.adaptive(minimum: 260, maximum: 420), spacing: 14)
    ]

    public init(viewModel: ToggleBoardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerBar

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(viewModel.slots) { slot in
                        ToggleSlotCard(
                            slot: slot,
                            hasBackup: viewModel.hasBackup(for: slot.id),
                            onToggle: { isOn in
                                viewModel.setToggle(isOn, for: slot.id)
                            },
                            onSelectAction: { action in
                                viewModel.selectAction(action, for: slot.id)
                            },
                            onBackup: {
                                viewModel.backupSlot(slot.id)
                            },
                            onRestore: {
                                viewModel.restoreSlot(slot.id)
                            }
                        )
                    }
                }

                logPanel
            }
            .padding(18)
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 520)
        #endif
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("FourToggleTemplate")
                    .font(.title2.bold())
                Text("4 công tắc mẫu · atomic staging + rename() · sandbox backup")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Backup All") {
                viewModel.backupAll()
            }
            .buttonStyle(.bordered)

            Button("Restore All") {
                viewModel.restoreAll()
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.receiptsBySlotID.isEmpty)
        }
    }

    private var logPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Transaction Log")
                    .font(.headline)
                Spacer()
                Button("Clear") {
                    viewModel.clearLogs()
                }
                .buttonStyle(.borderless)
                .disabled(viewModel.logs.isEmpty)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    if viewModel.logs.isEmpty {
                        Text("Chưa có log thao tác.")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(viewModel.logs.enumerated()), id: \.offset) { _, entry in
                            Text(entry)
                                .font(.caption.monospaced())
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(10)
            }
            .frame(minHeight: 130, maxHeight: 200)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.secondary.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

private struct ToggleSlotCard: View {
    let slot: ToggleSlot
    let hasBackup: Bool
    let onToggle: (Bool) -> Void
    let onSelectAction: (ToggleActionType) -> Void
    let onBackup: () -> Void
    let onRestore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(slot.title)
                        .font(.headline)
                    Text(slot.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Toggle(
                    "",
                    isOn: Binding(
                        get: { slot.isOn },
                        set: { onToggle($0) }
                    )
                )
                .labelsHidden()
                .toggleStyle(.switch)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Target: \(slot.targetIdentifier)")
                Text("Path: \(slot.relativeTargetPath)")
            }
            .font(.caption2.monospaced())
            .foregroundStyle(.secondary)

            Divider()

            HStack(spacing: 8) {
                Menu {
                    ForEach(ToggleActionType.allCases) { action in
                        Button {
                            onSelectAction(action)
                        } label: {
                            if action == slot.selectedAction {
                                Label(action.displayName, systemImage: "checkmark")
                            } else {
                                Text(action.displayName)
                            }
                        }
                    }
                } label: {
                    Label(slot.selectedAction.displayName, systemImage: "slider.horizontal.3")
                        .font(.caption)
                }

                Spacer()

                Button("Backup", action: onBackup)
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                Button("Restore", action: onRestore)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(!hasBackup)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(slot.isOn ? Color.accentColor.opacity(0.08) : Color.secondary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    slot.isOn ? Color.accentColor.opacity(0.45) : Color.secondary.opacity(0.2),
                    lineWidth: 1
                )
        )
    }
}
