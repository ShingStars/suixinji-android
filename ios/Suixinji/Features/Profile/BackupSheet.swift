import SwiftUI
import UniformTypeIdentifiers
import SuixinjiCore

struct BackupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    @State private var exportPassword = ""
    @State private var exportConfirmation = ""
    @State private var importPassword = ""
    @State private var exportDocument: BackupDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var note: String?
    @State private var isWorking = false

    private var canExport: Bool {
        exportPassword.count >= 8 && exportPassword == exportConfirmation
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("备份密码（至少 8 位）", text: $exportPassword)
                    SecureField("再次输入密码", text: $exportConfirmation)
                    Button {
                        export()
                    } label: {
                        Label("生成加密备份", systemImage: "square.and.arrow.up")
                    }
                    .disabled(!canExport || isWorking)
                } header: {
                    Text("导出")
                } footer: {
                    Text("生成与 Android 版兼容的 .sxj 文件，使用 AES-GCM 加密。密码不会保存在设备上，忘记后无法恢复。")
                }

                Section {
                    SecureField("备份密码", text: $importPassword)
                    Button {
                        showImporter = true
                    } label: {
                        Label("选择 .sxj 文件并恢复", systemImage: "square.and.arrow.down")
                    }
                    .disabled(importPassword.count < 8 || isWorking)
                } header: {
                    Text("恢复")
                } footer: {
                    Text("恢复会替换当前设备上的全部数据。来自 Android 的备份也会一并导入。")
                }

                Section {
                    Text("本地优先 · 无账号 · 无广告")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }
            }
            .navigationTitle("备份与恢复")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .data,
                defaultFilename: "suixinji-\(Day.today().iso).sxj"
            ) { result in
                switch result {
                case .success:
                    note = "备份已导出。"
                case .failure(let error):
                    note = "导出失败：\(error.localizedDescription)"
                }
                exportDocument = nil
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.data],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .alert("备份", isPresented: noteBinding) {
                Button("好", role: .cancel) { note = nil }
            } message: {
                Text(note ?? "")
            }
        }
    }

    private func export() {
        guard canExport else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            let data = try store.makeBackup(password: exportPassword)
            exportDocument = BackupDocument(data: data)
            showExporter = true
        } catch {
            note = error.localizedDescription
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            note = "无法读取文件：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                isWorking = true
                try store.restoreBackup(data, password: importPassword)
                isWorking = false
                importPassword = ""
                note = "恢复完成，已导入 \(store.data.events.count) 条日程。"
            } catch {
                isWorking = false
                note = "恢复失败：\(error.localizedDescription)"
            }
        }
    }

    private var noteBinding: Binding<Bool> {
        Binding(
            get: { note != nil },
            set: { if !$0 { note = nil } }
        )
    }
}
