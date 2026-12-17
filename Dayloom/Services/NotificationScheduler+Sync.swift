import SwiftData

extension NotificationScheduler {
    /// Re-plans every pending reminder from what is currently saved.
    func sync(context: ModelContext, showAge: Bool) async {
        let all = (try? context.fetch(FetchDescriptor<Occasion>())) ?? []
        await reschedule(all.map(\.info), showAge: showAge)
    }
}
