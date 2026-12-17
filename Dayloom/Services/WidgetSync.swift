import SwiftData
import WidgetKit

extension WidgetOccasion {
    init(_ o: Occasion) {
        self.init(
            id: o.uid, title: o.title, typeRaw: o.typeRaw, customLabel: o.customLabel,
            day: o.day, month: o.month, year: o.year, repeatsYearly: o.repeatsYearly
        )
    }
}

enum WidgetSync {
    /// Shares the current occasions with the Home Screen widget and asks it to refresh.
    static func update(occasions: [Occasion], showAge: Bool) {
        WidgetSnapshot(occasions: occasions.map(WidgetOccasion.init), showAge: showAge).save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
