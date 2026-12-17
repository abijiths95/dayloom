import SwiftData
import XCTest
@testable import Dayloom

@MainActor
final class BackupTests: XCTestCase {
    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: Occasion.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }

    private func occasion(_ title: String, uid: String = UUID().uuidString) -> Occasion {
        Occasion(
            uid: uid, title: title, type: .birthday, day: 3, month: 6, year: 1990, repeatsYearly: true,
            reminderHour: 9, reminderMinute: 30, notes: "Gift",
            offsets: [.onTheDay, ReminderOffset(value: 1, unit: .week)]
        )
    }

    func testRestoreBringsBackOccasionsIntoAFreshStore() throws {
        let source = try makeContext()
        source.insert(occasion("Mum"))
        source.insert(occasion("Dad"))
        let data = try BackupFile.data(for: try source.fetch(FetchDescriptor<Occasion>()))

        let fresh = try makeContext()
        XCTAssertEqual(try BackupFile.restore(data, into: fresh), 2)
        let restored = try fresh.fetch(FetchDescriptor<Occasion>(sortBy: [SortDescriptor(\.title)]))
        XCTAssertEqual(restored.map(\.title), ["Dad", "Mum"])
        XCTAssertEqual(restored.first?.offsets, [ReminderOffset(value: 1, unit: .week), .onTheDay])
        XCTAssertEqual(restored.first?.reminderMinute, 30)
        XCTAssertEqual(restored.first?.notes, "Gift")
    }

    func testRestoreNeverDuplicates() throws {
        let context = try makeContext()
        context.insert(occasion("Mum", uid: "a"))
        let data = try BackupFile.data(for: try context.fetch(FetchDescriptor<Occasion>()))
        XCTAssertEqual(try BackupFile.restore(data, into: context), 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Occasion>()).count, 1)
    }

    func testInspectReportsTimestampAndCount() throws {
        let context = try makeContext()
        context.insert(occasion("Mum"))
        let made = Date(timeIntervalSince1970: 1_800_000_000)
        let data = try BackupFile.data(for: try context.fetch(FetchDescriptor<Occasion>()), now: made)
        let info = try BackupFile.inspect(data)
        XCTAssertEqual(info.occasionCount, 1)
        XCTAssertEqual(info.createdAt, made)
    }

    func testNonBackupFileIsRejected() {
        XCTAssertThrowsError(try BackupFile.inspect(Data("nope".utf8))) {
            XCTAssertEqual($0 as? BackupError, .unreadable)
        }
    }

    func testMalformedEntriesAreSkipped() throws {
        let json = """
        {"version":1,"occasions":[
         {"uid":"x","title":"Bad month","typeRaw":"birthday","customLabel":"","day":3,"month":13,
          "repeatsYearly":true,"reminderHour":9,"reminderMinute":0,"notes":"","offsets":[],"createdAt":"2026-01-01T00:00:00Z"},
         {"uid":"y","title":"Fine","typeRaw":"event","customLabel":"","day":3,"month":6,
          "repeatsYearly":true,"reminderHour":9,"reminderMinute":0,"notes":"","offsets":[],"createdAt":"2026-01-01T00:00:00Z"}
        ]}
        """
        let context = try makeContext()
        XCTAssertEqual(try BackupFile.restore(Data(json.utf8), into: context), 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Occasion>()).first?.title, "Fine")
    }
}
