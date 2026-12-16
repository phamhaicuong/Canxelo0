import Foundation

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Điểm gắn resolver thật: ánh xạ `targetIdentifier` sang URL thư mục gốc của mục tiêu.
public protocol TargetRootResolving {
    func resolveRootURL(for targetIdentifier: String) throws -> URL
}

/// Resolver mặc định chạy an toàn trong `Documents/DemoTargets/<targetIdentifier>`.
public struct SandboxDocumentsResolver: TargetRootResolving {
    private let fileManager: FileManager
    private let baseFolderName: String

    public init(
        fileManager: FileManager = .default,
        baseFolderName: String = "DemoTargets"
    ) {
        self.fileManager = fileManager
        self.baseFolderName = baseFolderName
    }

    public func resolveRootURL(for targetIdentifier: String) throws -> URL {
        let sanitized = targetIdentifier
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sanitized.isEmpty,
              !sanitized.contains(".."),
              !sanitized.contains("/"),
              !sanitized.contains("\\") else {
            throw SafeFileTransactionError.invalidTargetIdentifier(targetIdentifier)
        }

        guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw SafeFileTransactionError.documentsDirectoryUnavailable
        }

        let rootURL = documentsURL
            .appendingPathComponent(baseFolderName, isDirectory: true)
            .appendingPathComponent(sanitized, isDirectory: true)

        try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
        return rootURL
    }
}

public enum SafeFileTransactionError: LocalizedError {
    case documentsDirectoryUnavailable
    case invalidTargetIdentifier(String)
    case invalidRelativePath(String)
    case missingBackupFile(URL)
    case renameFailed(source: URL, destination: URL, code: Int32)

    public var errorDescription: String? {
        switch self {
        case .documentsDirectoryUnavailable:
            return "Không tìm thấy thư mục Documents trong sandbox."
        case .invalidTargetIdentifier(let identifier):
            return "targetIdentifier không hợp lệ: '\(identifier)'."
        case .invalidRelativePath(let path):
            return "relativeTargetPath không hợp lệ hoặc vượt khỏi thư mục gốc: '\(path)'."
        case .missingBackupFile(let url):
            return "Không tìm thấy file backup tại: \(url.path)."
        case .renameFailed(let source, let destination, let code):
            let reason = String(cString: strerror(code))
            return "Atomic rename thất bại (\(source.lastPathComponent) -> \(destination.lastPathComponent)): \(reason) [errno \(code)]."
        }
    }
}

/// Dịch vụ giao dịch file an toàn: tạo backup, ghi đè atomic (staging + rename), và restore.
public final class SafeFileTransactionService {
    private let resolver: TargetRootResolving
    private let fileManager: FileManager
    private let backupFolderName = ".template_backups"

    public init(
        resolver: TargetRootResolving = SandboxDocumentsResolver(),
        fileManager: FileManager = .default
    ) {
        self.resolver = resolver
        self.fileManager = fileManager
    }

    /// Tạo backup tại `<root>/.template_backups/slot_<id>.bak`.
    @discardableResult
    public func backup(slot: ToggleSlot) throws -> ToggleBackupReceipt {
        let rootURL = try resolver.resolveRootURL(for: slot.targetIdentifier)
        let targetURL = try resolveTargetURL(rootURL: rootURL, relativePath: slot.relativeTargetPath)
        let backupURL = try makeBackupURL(rootURL: rootURL, slotID: slot.id)

        let existedBefore = fileManager.fileExists(atPath: targetURL.path)
        if existedBefore {
            let data = try Data(contentsOf: targetURL)
            try atomicWrite(data: data, to: backupURL)
        } else if fileManager.fileExists(atPath: backupURL.path) {
            try fileManager.removeItem(at: backupURL)
        }

        return ToggleBackupReceipt(
            slotID: slot.id,
            targetURL: targetURL,
            backupURL: backupURL,
            existedBefore: existedBefore
        )
    }

    /// Backup trước rồi ghi payload mới vào file đích theo cơ chế atomic staging + `rename()`.
    @discardableResult
    public func apply(slot: ToggleSlot) throws -> ToggleBackupReceipt {
        let receipt = try backup(slot: slot)
        let payload = try buildPayload(for: slot)
        try atomicWrite(data: payload, to: receipt.targetURL)
        return receipt
    }

    /// Khôi phục file đích từ biên nhận backup.
    public func restore(from receipt: ToggleBackupReceipt) throws {
        if !receipt.existedBefore {
            if fileManager.fileExists(atPath: receipt.targetURL.path) {
                try fileManager.removeItem(at: receipt.targetURL)
            }
            return
        }

        guard fileManager.fileExists(atPath: receipt.backupURL.path) else {
            throw SafeFileTransactionError.missingBackupFile(receipt.backupURL)
        }

        let backupData = try Data(contentsOf: receipt.backupURL)
        try atomicWrite(data: backupData, to: receipt.targetURL)
    }

    /// Trả về URL file đích hiện tại của một slot (dùng để hiển thị hoặc kiểm tra).
    public func targetURL(for slot: ToggleSlot) throws -> URL {
        let rootURL = try resolver.resolveRootURL(for: slot.targetIdentifier)
        return try resolveTargetURL(rootURL: rootURL, relativePath: slot.relativeTargetPath)
    }

    // MARK: - Payload & Atomic Helpers

    /// Logic tạo nội dung ghi xuống file đích. Tuỳ biến hàm này khi gắn mục tiêu thật.
    private func buildPayload(for slot: ToggleSlot) throws -> Data {
        let payload = TemplatePayload(
            slotID: slot.id,
            title: slot.title,
            targetIdentifier: slot.targetIdentifier,
            action: slot.selectedAction.rawValue,
            enabled: slot.isOn,
            updatedAt: ISO8601DateFormatter().string(from: Date())
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(payload)
    }

    private func resolveTargetURL(rootURL: URL, relativePath: String) throws -> URL {
        let trimmed = relativePath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("/") else {
            throw SafeFileTransactionError.invalidRelativePath(relativePath)
        }

        let standardizedRoot = rootURL.standardizedFileURL
        let candidate = standardizedRoot.appendingPathComponent(trimmed).standardizedFileURL
        let rootPrefix = standardizedRoot.path.hasSuffix("/")
            ? standardizedRoot.path
            : standardizedRoot.path + "/"

        guard candidate.path.hasPrefix(rootPrefix) else {
            throw SafeFileTransactionError.invalidRelativePath(relativePath)
        }

        return candidate
    }

    private func makeBackupURL(rootURL: URL, slotID: Int) throws -> URL {
        let backupDir = rootURL.appendingPathComponent(backupFolderName, isDirectory: true)
        try fileManager.createDirectory(at: backupDir, withIntermediateDirectories: true)
        return backupDir.appendingPathComponent("slot_\(slotID).bak", isDirectory: false)
    }

    private func atomicWrite(data: Data, to destinationURL: URL) throws {
        let parentDir = destinationURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: parentDir, withIntermediateDirectories: true)

        // Đặt file staging cùng thư mục đích để rename() luôn nằm trên cùng filesystem (atomic).
        let stagingURL = parentDir.appendingPathComponent(
            ".\(destinationURL.lastPathComponent).staging.\(UUID().uuidString)",
            isDirectory: false
        )

        do {
            try data.write(to: stagingURL, options: [])
            let result = rename(stagingURL.path, destinationURL.path)
            if result != 0 {
                let code = errno
                try? fileManager.removeItem(at: stagingURL)
                throw SafeFileTransactionError.renameFailed(
                    source: stagingURL,
                    destination: destinationURL,
                    code: code
                )
            }
        } catch {
            if fileManager.fileExists(atPath: stagingURL.path) {
                try? fileManager.removeItem(at: stagingURL)
            }
            throw error
        }
    }
}

private struct TemplatePayload: Codable {
    let slotID: Int
    let title: String
    let targetIdentifier: String
    let action: String
    let enabled: Bool
    let updatedAt: String
}
