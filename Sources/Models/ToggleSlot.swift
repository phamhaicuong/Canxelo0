import Foundation

/// Các hành động mẫu mà mỗi công tắc có thể thực thi khi bật/tắt.
public enum ToggleActionType: String, CaseIterable, Identifiable, Codable, Hashable {
    case writeConfig = "write_config"
    case patchFlag = "patch_flag"
    case applyPreset = "apply_preset"
    case resetState = "reset_state"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .writeConfig:
            return "Write Config"
        case .patchFlag:
            return "Patch Flag"
        case .applyPreset:
            return "Apply Preset"
        case .resetState:
            return "Reset State"
        }
    }

    public var summary: String {
        switch self {
        case .writeConfig:
            return "Ghi cấu hình JSON mẫu ra file đích"
        case .patchFlag:
            return "Cập nhật cờ trạng thái cho mục tiêu"
        case .applyPreset:
            return "Áp dụng bộ thông số mặc định"
        case .resetState:
            return "Đặt lại nội dung về trạng thái cơ bản"
        }
    }
}

/// Biên nhận backup để phục vụ thao tác restore an toàn cho từng công tắc.
public struct ToggleBackupReceipt: Identifiable, Codable, Equatable, Hashable {
    public let id: UUID
    public let slotID: Int
    public let targetURL: URL
    public let backupURL: URL
    public let existedBefore: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        slotID: Int,
        targetURL: URL,
        backupURL: URL,
        existedBefore: Bool,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.slotID = slotID
        self.targetURL = targetURL
        self.backupURL = backupURL
        self.existedBefore = existedBefore
        self.createdAt = createdAt
    }
}

/// Mô hình dữ liệu cho từng công tắc trong bộ khung 4 công tắc.
public struct ToggleSlot: Identifiable, Codable, Equatable, Hashable {
    public let id: Int
    public var title: String
    public var subtitle: String
    public var targetIdentifier: String
    public var relativeTargetPath: String
    public var isOn: Bool
    public var selectedAction: ToggleActionType

    public init(
        id: Int,
        title: String,
        subtitle: String,
        targetIdentifier: String,
        relativeTargetPath: String,
        isOn: Bool = false,
        selectedAction: ToggleActionType = .writeConfig
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.targetIdentifier = targetIdentifier
        self.relativeTargetPath = relativeTargetPath
        self.isOn = isOn
        self.selectedAction = selectedAction
    }

    /// 4 công tắc mẫu mặc định. Thay `targetIdentifier` và `relativeTargetPath` khi gắn mục tiêu thật.
    public static func sampleSlots() -> [ToggleSlot] {
        [
            ToggleSlot(
                id: 1,
                title: "Slot 1 · Core Config",
                subtitle: "Cấu hình chính (demo)",
                targetIdentifier: "target_alpha",
                relativeTargetPath: "config/core.json",
                isOn: false,
                selectedAction: .writeConfig
            ),
            ToggleSlot(
                id: 2,
                title: "Slot 2 · Feature Flags",
                subtitle: "Cờ tính năng (demo)",
                targetIdentifier: "target_beta",
                relativeTargetPath: "flags/features.json",
                isOn: false,
                selectedAction: .patchFlag
            ),
            ToggleSlot(
                id: 3,
                title: "Slot 3 · Runtime Preset",
                subtitle: "Bộ thông số chạy (demo)",
                targetIdentifier: "target_gamma",
                relativeTargetPath: "presets/runtime.json",
                isOn: false,
                selectedAction: .applyPreset
            ),
            ToggleSlot(
                id: 4,
                title: "Slot 4 · Fallback Profile",
                subtitle: "Hồ sơ dự phòng (demo)",
                targetIdentifier: "target_delta",
                relativeTargetPath: "profiles/fallback.json",
                isOn: false,
                selectedAction: .resetState
            )
        ]
    }
}
