import SwiftUI
import WidgetKit

struct UpcomingWidgetView: View {
    let entry: OccasionEntry
    @Environment(\.widgetFamily) private var family

    private var capacity: Int {
        switch family {
        case .systemMedium: return 3
        case .systemLarge: return 5
        default: return 1
        }
    }

    var body: some View {
        if entry.items.isEmpty {
            emptyState
        } else if family == .systemSmall, let first = entry.items.first {
            small(first)
        } else {
            list
        }
    }

    // MARK: Small

    private func small(_ item: WidgetSnapshot.Upcoming) -> some View {
        let type = item.info.type
        return VStack(alignment: .leading, spacing: 6) {
            Text("Next up")
                .font(.caption2.weight(.semibold)).textCase(.uppercase).tracking(0.8)
                .foregroundStyle(Theme.onSurfaceVariant)
            Image(systemName: type.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(type.accent)
                .frame(width: 38, height: 38)
                .background(type.container, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Spacer(minLength: 0)
            Text(item.info.title)
                .font(.headline).foregroundStyle(Theme.onSurface)
                .lineLimit(2).minimumScaleFactor(0.85)
            Text(subtitle(item))
                .font(.caption).foregroundStyle(Theme.onSurfaceVariant).lineLimit(1)
            badge(item)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Medium / large

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Upcoming")
                    .font(.caption.weight(.semibold)).textCase(.uppercase).tracking(0.8)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Spacer()
                if family == .systemLarge {
                    Text(entry.date.formatted(.dateTime.month(.wide).year()))
                        .font(.caption).foregroundStyle(Theme.onSurfaceVariant)
                }
            }
            ForEach(entry.items.prefix(capacity)) { item in
                row(item)
            }
            Spacer(minLength: 0)
        }
    }

    private func row(_ item: WidgetSnapshot.Upcoming) -> some View {
        let type = item.info.type
        return HStack(spacing: 10) {
            Image(systemName: type.symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(type.accent)
                .frame(width: 32, height: 32)
                .background(type.container, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(item.info.title)
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onSurface).lineLimit(1)
                Text(subtitle(item))
                    .font(.caption).foregroundStyle(Theme.onSurfaceVariant).lineLimit(1)
            }
            Spacer(minLength: 4)
            badge(item)
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: Pieces

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "calendar.badge.plus").font(.title2).foregroundStyle(Theme.primary)
            Text("No occasions yet").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onSurface)
            Text("Open Dayloom to add one").font(.caption).foregroundStyle(Theme.onSurfaceVariant)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func badge(_ item: WidgetSnapshot.Upcoming) -> some View {
        let days = Countdown.days(from: entry.date, to: item.date)
        let type = item.info.type
        return Text(Countdown.badge(from: entry.date, to: item.date))
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .foregroundStyle(days <= 1 ? type.onAccent : Theme.onSurfaceVariant)
            .background(days <= 1 ? type.accent : Theme.container, in: Capsule())
            .fixedSize()
    }

    private func subtitle(_ item: WidgetSnapshot.Upcoming) -> String {
        let when = item.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return "\(when) · \(item.info.detail(on: item.date, showAge: entry.showAge))"
    }
}
