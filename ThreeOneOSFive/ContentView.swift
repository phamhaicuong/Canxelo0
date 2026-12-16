import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    // 4 chức năng chính
    @AppStorage("canxelo0.feature1") private var feature1Enabled = false
    @AppStorage("canxelo0.feature2") private var feature2Enabled = false
    @AppStorage("canxelo0.feature3") private var feature3Enabled = false
    @AppStorage("canxelo0.feature4") private var feature4Enabled = false

    // Đường dẫn file đích & danh sách đường dẫn đã thêm
    @AppStorage("canxelo0.activePath") private var activePath = ""
    @AppStorage("canxelo0.savedPaths") private var savedPathsRaw = ""

    @State private var showLogs = false
    @State private var statusMessage = "Sẵn sàng"

    private var savedPaths: [String] {
        savedPathsRaw
            .split(separator: "\n")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Hệ thống (3105 Core)")) {
                    HStack {
                        Label("Trạng thái", systemImage: "cpu")
                        Spacer()
                        Text(statusMessage)
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    HStack {
                        Label("Thiết bị", systemImage: "iphone")
                        Spacer()
                        Text("iOS \(AppInfo.osVersion) (\(AppInfo.osBuild))")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }

                Section(header: Text("Menu Chức Năng (4)")) {
                    Toggle(isOn: $feature1Enabled) {
                        Label("Chức năng 1", systemImage: "1.circle")
                    }
                    Toggle(isOn: $feature2Enabled) {
                        Label("Chức năng 2", systemImage: "2.circle")
                    }
                    Toggle(isOn: $feature3Enabled) {
                        Label("Chức năng 3", systemImage: "3.circle")
                    }
                    Toggle(isOn: $feature4Enabled) {
                        Label("Chức năng 4", systemImage: "4.circle")
                    }
                }

                Section(header: Text("Đường dẫn dán file")) {
                    HStack(spacing: 8) {
                        TextField("Nhập hoặc dán đường dẫn...", text: $activePath)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .font(.system(.footnote, design: .monospaced))

                        Button("Dán") {
                            if let clip = UIPasteboard.general.string {
                                activePath = clip.trimmingCharacters(in: .whitespacesAndNewlines)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    HStack {
                        Button {
                            addCurrentPath()
                        } label: {
                            Label("Thêm vào danh sách", systemImage: "plus.circle")
                        }
                        .disabled(activePath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Spacer()

                        if !activePath.isEmpty {
                            Button("Xóa", role: .destructive) {
                                activePath = ""
                            }
                            .font(.caption)
                        }
                    }

                    if !savedPaths.isEmpty {
                        ForEach(savedPaths, id: \.self) { path in
                            Button {
                                activePath = path
                            } label: {
                                HStack {
                                    Text(path)
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Spacer()
                                    if activePath == path {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.accentColor)
                                    }
                                }
                            }
                        }
                        .onDelete(perform: deletePaths)
                    }
                }

                Section {
                    Button {
                        executeSelectedFeatures()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Thực thi (Đọc / Ghi)", systemImage: "play.fill")
                                .font(.headline)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Canxelo0")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showLogs = true
                    } label: {
                        Image(systemName: "doc.text.magnifyingglass")
                    }
                }
            }
            .sheet(isPresented: $showLogs) {
                LogView()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func addCurrentPath() {
        let trimmed = activePath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !savedPaths.contains(trimmed) else { return }
        var list = savedPaths
        list.append(trimmed)
        savedPathsRaw = list.joined(separator: "\n")
    }

    private func deletePaths(at offsets: IndexSet) {
        var list = savedPaths
        list.remove(atOffsets: offsets)
        savedPathsRaw = list.joined(separator: "\n")
    }

    private func executeSelectedFeatures() {
        let active = [
            feature1Enabled ? "F1" : nil,
            feature2Enabled ? "F2" : nil,
            feature3Enabled ? "F3" : nil,
            feature4Enabled ? "F4" : nil
        ].compactMap { $0 }

        let target = activePath.trimmingCharacters(in: .whitespacesAndNewlines)
        log("Canxelo0: execute active=\(active) target=\(target.isEmpty ? "<none>" : target)")
        statusMessage = active.isEmpty ? "Chưa bật chức năng" : "Đã chạy: \(active.joined(separator: ", "))"
    }
}
