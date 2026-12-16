import Foundation
import SwiftUI

/// ViewModel điều phối trạng thái 4 công tắc, hành động, backup/restore và nhật ký thao tác.
@MainActor
public final class ToggleBoardViewModel: ObservableObject {
    @Published public private(set) var slots: [ToggleSlot]
    @Published public private(set) var receiptsBySlotID: [Int: ToggleBackupReceipt] = [:]
    @Published public private(set) var logs: [String] = []

    private let transactionService: SafeFileTransactionService
    private let timestampFormatter: DateFormatter

    public init(
        slots: [ToggleSlot] = ToggleSlot.sampleSlots(),
        transactionService: SafeFileTransactionService = SafeFileTransactionService()
    ) {
        self.slots = slots
        self.transactionService = transactionService

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        self.timestampFormatter = formatter

        appendLog("Sẵn sàng với \(slots.count) công tắc mẫu (SandboxDocumentsResolver).")
    }

    public func setToggle(_ isOn: Bool, for slotID: Int) {
        guard let index = slots.firstIndex(where: { $0.id == slotID }) else { return }
        let previousState = slots[index].isOn
        slots[index].isOn = isOn

        do {
            let receipt = try transactionService.apply(slot: slots[index])
            receiptsBySlotID[slotID] = receipt
            let stateText = isOn ? "ON" : "OFF"
            appendLog("[\(slots[index].title)] -> \(stateText) (\(slots[index].selectedAction.displayName)) | Ghi atomic: \(receipt.targetURL.lastPathComponent)")
        } catch {
            // Hoàn tác trạng thái UI nếu ghi file thất bại để giữ đồng bộ.
            slots[index].isOn = previousState
            appendLog("LỖI [\(slots[index].title)]: \(error.localizedDescription)")
        }
    }

    public func selectAction(_ action: ToggleActionType, for slotID: Int) {
        guard let index = slots.firstIndex(where: { $0.id == slotID }) else { return }
        slots[index].selectedAction = action
        appendLog("[\(slots[index].title)] Chọn hành động: \(action.displayName)")
    }

    public func backupSlot(_ slotID: Int) {
        guard let slot = slots.first(where: { $0.id == slotID }) else { return }
        do {
            let receipt = try transactionService.backup(slot: slot)
            receiptsBySlotID[slotID] = receipt
            let detail = receipt.existedBefore
                ? "Đã lưu \(receipt.backupURL.lastPathComponent)"
                : "File đích chưa tồn tại (ghi nhận trạng thái trống)"
            appendLog("BACKUP [\(slot.title)]: \(detail)")
        } catch {
            appendLog("LỖI BACKUP [\(slot.title)]: \(error.localizedDescription)")
        }
    }

    public func restoreSlot(_ slotID: Int) {
        guard let index = slots.firstIndex(where: { $0.id == slotID }) else { return }
        let slot = slots[index]
        guard let receipt = receiptsBySlotID[slotID] else {
            appendLog("RESTORE [\(slot.title)]: Chưa có biên nhận backup.")
            return
        }

        do {
            try transactionService.restore(from: receipt)
            appendLog("RESTORE [\(slot.title)]: Đã khôi phục \(receipt.targetURL.lastPathComponent).")
        } catch {
            appendLog("LỖI RESTORE [\(slot.title)]: \(error.localizedDescription)")
        }
    }

    public func backupAll() {
        for slot in slots {
            backupSlot(slot.id)
        }
    }

    public func restoreAll() {
        for slot in slots where receiptsBySlotID[slot.id] != nil {
            restoreSlot(slot.id)
        }
    }

    public func hasBackup(for slotID: Int) -> Bool {
        receiptsBySlotID[slotID] != nil
    }

    public func clearLogs() {
        logs.removeAll()
    }

    private func appendLog(_ message: String) {
        let stamp = timestampFormatter.string(from: Date())
        logs.insert("[\(stamp)] \(message)", at: 0)
    }
}
