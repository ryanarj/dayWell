import DaywellCore
import SwiftUI
import UniformTypeIdentifiers

struct BackupExportSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var exportedURL: URL?
    @State private var exportedByteCount: Int = 0
    @State private var errorMessage: String?
    @State private var isWorking = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.dwCanvas.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: DWSpacing.lg) {
                        DWCard(
                            title: "Protect your backup",
                            subtitle: "Choose a password to encrypt your data. Daywell cannot recover your backup if you forget this password."
                        ) {
                            VStack(alignment: .leading, spacing: DWSpacing.md) {
                                SecureField("Enter password", text: $password)
                                    .textFieldStyle(.roundedBorder)
                                    .accessibilityLabel("Backup password input")

                                SecureField("Confirm password", text: $confirmPassword)
                                    .textFieldStyle(.roundedBorder)
                                    .accessibilityLabel("Confirm backup password input")

                                if let errorMessage {
                                    Text(errorMessage)
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwClay)
                                        .accessibilityLabel("Export error: \(errorMessage)")
                                }
                            }
                        }

                        if let exportedURL {
                            DWCard(
                                title: "Backup ready",
                                subtitle: "\(exportedByteCount) bytes encrypted with AES-GCM."
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.md) {
                                    ShareLink(
                                        item: exportedURL,
                                        preview: SharePreview("Daywell Encrypted Backup", icon: Image(systemName: "lock.shield.fill"))
                                    ) {
                                        Label("Share or Save Backup", systemImage: "square.and.arrow.up")
                                            .font(.dwBody)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, DWSpacing.xs)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(Color.dwSageDeep)
                                    .accessibilityLabel("Share or save backup file button")
                                }
                            }
                        } else {
                            if isWorking {
                                HStack(spacing: DWSpacing.sm) {
                                    ProgressView()
                                    Text("Protecting your backup…")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            DWButton("Create Encrypted Backup", style: .primary) {
                                createBackup()
                            }
                            .disabled(isWorking)
                            .accessibilityLabel("Create encrypted backup button")
                        }
                    }
                    .padding(DWSpacing.screenMargin)
                }
            }
            .navigationTitle("Export Backup")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func createBackup() {
        guard !password.isEmpty else {
            errorMessage = "Please enter a password."
            return
        }
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return
        }

        isWorking = true
        errorMessage = nil
        let exportPassword = password
        Task {
            defer { isWorking = false }
            do {
                let data = try await viewModel.exportEncryptedBackupAsync(password: exportPassword)
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                let dateStr = formatter.string(from: Date())
                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("Daywell-Backup-\(dateStr).daywell")
                try data.write(to: tempURL)

                exportedURL = tempURL
                exportedByteCount = data.count
                errorMessage = nil
            } catch {
                errorMessage = "We couldn't create your backup. Please try again."
            }
        }
    }
}

struct BackupImportSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var password = ""
    @State private var selectedData: Data?
    @State private var selectedFileName: String?
    @State private var importMode: ImportMode = .merge
    @State private var isShowingFilePicker = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var isWorking = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.dwCanvas.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: DWSpacing.lg) {
                        DWCard(
                            title: "Select backup file",
                            subtitle: "Choose a .daywell backup file previously exported from Daywell."
                        ) {
                            VStack(alignment: .leading, spacing: DWSpacing.md) {
                                if let selectedFileName {
                                    HStack {
                                        Image(systemName: "doc.fill")
                                            .foregroundStyle(Color.dwSageDeep)
                                        Text(selectedFileName)
                                            .font(.dwBody)
                                            .foregroundStyle(Color.dwInk)
                                        Spacer()
                                        Button("Change") {
                                            isShowingFilePicker = true
                                        }
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwSageDeep)
                                    }
                                } else {
                                    Button {
                                        isShowingFilePicker = true
                                    } label: {
                                        Label("Choose .daywell file", systemImage: "folder")
                                            .font(.dwBody)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, DWSpacing.xs)
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(Color.dwSageDeep)
                                    .accessibilityLabel("Choose backup file button")
                                }
                            }
                        }

                        if selectedData != nil {
                            DWCard(
                                title: "Password & Mode",
                                subtitle: "Enter the password used when this backup was created."
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.md) {
                                    SecureField("Backup password", text: $password)
                                        .textFieldStyle(.roundedBorder)
                                        .accessibilityLabel("Import backup password input")

                                    VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                        Text("Restore mode")
                                            .font(.dwHeadline)
                                            .foregroundStyle(Color.dwInk)

                                        Picker("Restore mode", selection: $importMode) {
                                            Text("Merge with existing").tag(ImportMode.merge)
                                            Text("Replace all data").tag(ImportMode.replace)
                                        }
                                        .pickerStyle(.segmented)
                                        .accessibilityLabel("Restore mode picker")

                                        Text(importMode == .merge
                                             ? "Adds items from the backup without deleting your current data."
                                             : "Replaces all current items on this iPhone with the backup.")
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwInkSoft)
                                    }

                                    if let errorMessage {
                                        Text(errorMessage)
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwClay)
                                            .accessibilityLabel("Import error: \(errorMessage)")
                                    }

                                    if let successMessage {
                                        Text(successMessage)
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwSageDeep)
                                            .accessibilityLabel("Import success: \(successMessage)")
                                    }
                                }
                            }

                            if isWorking {
                                HStack(spacing: DWSpacing.sm) {
                                    ProgressView()
                                    Text("Opening your backup…")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }

                            DWButton("Restore Backup", style: .primary) {
                                runImport()
                            }
                            .disabled(isWorking)
                            .accessibilityLabel("Restore backup button")
                        }
                    }
                    .padding(DWSpacing.screenMargin)
                }
            }
            .navigationTitle("Import Backup")
            .fileImporter(
                isPresented: $isShowingFilePicker,
                allowedContentTypes: [.data, .item],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    if url.startAccessingSecurityScopedResource() {
                        defer { url.stopAccessingSecurityScopedResource() }
                        if let data = try? Data(contentsOf: url) {
                            selectedData = data
                            selectedFileName = url.lastPathComponent
                            errorMessage = nil
                        }
                    }
                case .failure:
                    errorMessage = "Could not open selected file."
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func runImport() {
        guard let data = selectedData else {
            errorMessage = "Please choose a backup file first."
            return
        }
        guard !password.isEmpty else {
            errorMessage = "Please enter the backup password."
            return
        }

        isWorking = true
        errorMessage = nil
        let importPassword = password
        let mode = importMode
        Task {
            defer { isWorking = false }
            do {
                try await viewModel.importEncryptedBackupAsync(data: data, password: importPassword, mode: mode)
                successMessage = "Backup restored successfully."
                errorMessage = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    dismiss()
                }
            } catch let error as DaywellBackupError {
                switch error {
                case .invalidPasswordOrCorrupted:
                    errorMessage = "Invalid password or corrupted backup file. Your existing data was not changed."
                case .invalidFormat:
                    errorMessage = "The selected file is not a valid Daywell backup."
                case .emptyPassword:
                    errorMessage = "Please enter the backup password."
                }
            } catch {
                errorMessage = "We couldn't restore the backup right now."
            }
        }
    }
}
