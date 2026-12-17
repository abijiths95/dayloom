import SwiftData

extension NotificationScheduler {
    /// Re-plans every pending reminder from what is currently saved, and refreshes the Home Screen widget.
    func sync(context: ModelContext, showAge: Bool) async {
        let all = (try? context.fetch(FetchDescriptor<Occasion>())) ?? []
        WidgetSync.update(occasions: all, showAge: showAge)
        await reschedule(all.map(\.info), showAge: showAge)
    }
}
