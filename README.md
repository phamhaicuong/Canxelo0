# FourToggleTemplate

Bộ khung SwiftUI 4 công tắc dạng mẫu (template) gọn nhẹ, tách lớp rõ ràng để tự gắn mục tiêu thật sau này.

## Cấu trúc

- `Sources/Models/ToggleSlot.swift`: Định nghĩa 4 công tắc mẫu (`ToggleSlot.sampleSlots()`), loại hành động (`ToggleActionType`) và `ToggleBackupReceipt`.
- `Sources/Services/SafeFileTransactionService.swift`:
  - `TargetRootResolving`: Protocol điểm gắn resolver thật. Mặc định dùng `SandboxDocumentsResolver` (chạy an toàn trong `Documents/DemoTargets`).
  - `SafeFileTransactionService`: Tạo backup (`.template_backups/slot_<id>.bak`), ghi đè atomic qua file staging + `rename()`, và `restore(from:)`.
- `Sources/ViewModels/ToggleBoardViewModel.swift`: Quản lý trạng thái 4 công tắc, chọn hành động, backup/restore và transaction log.
- `Sources/Views/ToggleBoardView.swift`: Giao diện 4 thẻ công tắc + menu chọn hành động + nút Backup/Restore + log.
- `Sources/FourToggleTemplateApp.swift`: Entry point SwiftUI.
- `.github/workflows/build.yml`: Workflow GitHub Actions chạy `swift build` trên `macos-latest`.

## Cách gắn mục tiêu thật

1. Tạo một `struct`/`class` conform `TargetRootResolving` để trả về `URL` thư mục đích theo `targetIdentifier`.
2. Truyền resolver đó vào `SafeFileTransactionService(resolver: ...)` trong `ToggleBoardViewModel`.
3. Chỉnh lại `ToggleSlot.sampleSlots()` với `targetIdentifier`, `relativeTargetPath` và logic payload trong `SafeFileTransactionService.apply(slot:)`.
