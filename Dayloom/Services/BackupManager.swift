import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Automatic backup (daily, and whenever an occasion is added) into a folder the user picks in the Files app
/// (for example in iCloud Drive, which survives deleting the app). Each backup replaces the previous one.
@MainActor
final class BackupManager: ObservableObject {
    @Published private(set) var folderName: String?
    @Published private(set) var lastBackup: Date?
    @Published private(set) var lastError: String?

    private let defaults: UserDefaults
    private enum Key {
        static let bookmark = "backupFolderBookmark"
        static let folderName = "backupFolderName"
        static let lastBackup = "lastBackupDate"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        folderName = defaults.string(forKey: Key.folderName)
        lastBackup = defaults.object(forKey: Key.lastBackup) as? Date
    }

    var hasFolder: Bool { defaults.data(forKey: Key.bookmark) != nil }

    /// Remembers the folder chosen in the Files picker and backs up straight away.
    func setFolder(_ url: URL, context: ModelContext) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            defaults.set(try url.bookmarkData(), forKey: Key.bookmark)
            defaults.set(url.lastPathComponent, forKey: Key.folderName)
            folderName = url.lastPathComponent
            lastError = nil
            backUpNow(context: context)
        } catch {
            lastError = "Couldn't use that folder. Pick another one."
        }
    }

    func clearFolder() {
        defaults.removeObject(forKey: Key.bookmark)
        defaults.removeObject(forKey: Key.folderName)
        folderName = nil
        lastError = nil
    }

    /// Backs up once per calendar day.
    func backUpIfDue(context: ModelContext) {
        guard hasFolder else { return }
        if let lastBackup, Calendar.current.isDateInToday(lastBackup) { return }
        backUpNow(context: context)
    }

    func backUpNow(context: ModelContext) {
        guard let bookmark = defaults.data(forKey: Key.bookmark) else { return }
        let occasions = (try? context.fetch(FetchDescriptor<Occasion>())) ?? []
        // Never replace a good backup with an empty one, e.g. right after reinstalling.
        guard !occasions.isEmpty else {
            lastError = "Nothing to back up yet. Your existing backup was left as it is."
            return
        }
        do {
            var stale = false
            let folder = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }

            let data = try BackupFile.data(for: occasions)
            let file = folder.appending(path: BackupFile.fileName)
            var coordinationError: NSError?
            var writeError: Error?
            NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &coordinationError) { url in
                do { try data.write(to: url, options: .atomic) } catch { writeError = error }
            }
            if let failure = coordinationError ?? writeError.map({ $0 as NSError }) { throw failure }

            if stale { defaults.set(try folder.bookmarkData(), forKey: Key.bookmark) }
            let now = Date.now
            lastBackup = now
            defaults.set(now, forKey: Key.lastBackup)
            lastError = nil
        } catch {
            lastError = "Backup failed. Choose the backup folder again."
        }
    }
}

/// A JSON file handed to the Files "Save" sheet for a manual export.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
