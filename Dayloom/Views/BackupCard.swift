import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Backup controls: automatic daily backup to a Files folder, plus manual export and import.
struct BackupCard: View {
    @EnvironmentObject private var backup: BackupManager
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationScheduler
    @Environment(\.modelContext) private var context

    private enum PickerMode { case folder, restore }

    @State private var pickerMode: PickerMode = .restore
    @State private var showingImporter = false
    @State private var showingExporter = false
    @State private var exportDocument = BackupDocument()
    @State private var message: String?
    @State private var pendingRestore: PendingRestore?

    /// A backup the user picked, held until they confirm.
    private struct PendingRestore: Identifiable {
        let id = UUID()
        let data: Data
        let info: BackupInfo
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pick a folder in Files, ideally in iCloud Drive. Dayloom saves your occasions there once a day, replacing the previous backup, so deleting the app doesn't lose them.")
                .font(.footnote)
                .foregroundStyle(Theme.onSurfaceVariant)

            VStack(alignment: .leading, spacing: 4) {
                if let folder = backup.folderName {
                    row("folder.fill", "Saving to “\(folder)”")
                    if let last = backup.lastBackup {
                        row("checkmark.circle.fill", "Last backup \(last.formatted(.dateTime.day().month(.abbreviated).hour().minute()))")
                    }
                } else {
                    row("exclamationmark.triangle.fill", "No backup folder chosen yet", tint: Theme.error)
                }
                if let error = backup.lastError {
                    row("xmark.octagon.fill", error, tint: Theme.error)
                }
            }

            HStack(spacing: 8) {
                action(backup.hasFolder ? "Change folder" : "Choose folder", "folder.badge.plus") {
                    pickerMode = .folder
                    showingImporter = true
                }
                if backup.hasFolder {
                    action("Back up now", "arrow.clockwise") {
                        backup.backUpNow(context: context)
                        if backup.lastError == nil { message = "Backed up." }
                    }
                }
            }

            HStack(spacing: 8) {
                action("Export", "square.and.arrow.up") { export() }
                action("Import", "square.and.arrow.down") {
                    pickerMode = .restore
                    showingImporter = true
                }
            }

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .card()
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: pickerMode == .folder ? [.folder] : [.json]
        ) { result in handleImport(result) }
        .alert("Restore this backup?", isPresented: Binding(
            get: { pendingRestore != nil },
            set: { if !$0 { pendingRestore = nil } }
        ), presenting: pendingRestore) { item in
            Button("Restore") { confirmRestore(item) }
            Button("Cancel", role: .cancel) {}
        } message: { item in
            Text(details(item.info))
        }
        .fileExporter(
            isPresented: $showingExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: BackupFile.fileName.replacingOccurrences(of: ".json", with: "")
        ) { result in
            if case .success = result { message = "Exported." }
            if case .failure = result { message = "Couldn't export." }
        }
    }

    private func row(_ symbol: String, _ text: String, tint: Color = Theme.primary) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: symbol).font(.caption).foregroundStyle(tint)
            Text(text).font(.caption).foregroundStyle(Theme.onSurface)
        }
    }

    private func action(_ title: String, _ symbol: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: symbol)
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(Theme.primary)
                .background(Theme.container, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func export() {
        let occasions = (try? context.fetch(FetchDescriptor<Occasion>())) ?? []
        guard !occasions.isEmpty else {
            message = "Nothing to export yet."
            return
        }
        do {
            exportDocument = BackupDocument(data: try BackupFile.data(for: occasions))
            showingExporter = true
        } catch {
            message = "Couldn't export."
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        switch pickerMode {
        case .folder:
            backup.setFolder(url, context: context)
            message = backup.lastError == nil ? "Backup folder set." : nil
        case .restore:
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                pendingRestore = PendingRestore(data: data, info: try BackupFile.inspect(data))
            } catch {
                message = "That file isn't a Dayloom backup."
            }
        }
    }

    private func confirmRestore(_ item: PendingRestore) {
        do {
            let added = try BackupFile.restore(item.data, into: context)
            message = added == 0
                ? "Nothing new in that file."
                : "Restored \(added) occasion\(added == 1 ? "" : "s")."
            if added > 0 {
                Task { await notifications.sync(context: context, showAge: settings.showAge) }
            }
        } catch {
            message = "Couldn't restore that file."
        }
    }

    private func details(_ info: BackupInfo) -> String {
        var lines: [String] = []
        if let made = info.createdAt {
            lines.append("Backed up: \(made.formatted(.dateTime.day().month(.abbreviated).year().hour().minute()))")
        } else {
            lines.append("Backed up: date not recorded")
        }
        lines.append("\(info.occasionCount) occasion\(info.occasionCount == 1 ? "" : "s")")
        lines.append("Occasions already in the app are kept.")
        return lines.joined(separator: "\n")
    }
}
