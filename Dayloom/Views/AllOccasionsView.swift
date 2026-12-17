import SwiftData
import SwiftUI

struct AllOccasionsView: View {
    @Query private var occasions: [Occasion]
    @EnvironmentObject private var settings: AppSettings

    enum Sort: String, CaseIterable, Identifiable {
        case date = "By next date", name = "By name", type = "By type"
        var id: String { rawValue }
    }

    @State private var search = ""
    @State private var filter: OccasionType?
    @State private var sort: Sort = .date
    @State private var showCalendar = DebugFlags.showCalendar
    @State private var showForm = false
    @State private var month = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: .now)) ?? .now

    private var today: Date { Calendar.current.startOfDay(for: .now) }

    private struct Item: Identifiable {
        let occasion: Occasion
        let date: Date
        var id: String { occasion.uid }
    }

    private var filtered: [Occasion] {
        occasions.filter { o in
            (filter == nil || o.type == filter)
                && (search.isEmpty || o.title.localizedCaseInsensitiveContains(search))
        }
    }

    /// Next occurrence, or the last one for finished one-offs (shown as "Past").
    private func item(for o: Occasion) -> Item {
        let d = o.info.date
        let next = d.nextOccurrence(onOrAfter: today)
        let fallback = d.date(inYear: d.year ?? Calendar.current.component(.year, from: today))
        return Item(occasion: o, date: next ?? fallback)
    }

    private var sorted: [Item] {
        let items = filtered.map(item(for:))
        switch sort {
        case .date: return items.sorted { $0.date < $1.date }
        case .name: return items.sorted { $0.occasion.title.localizedCaseInsensitiveCompare($1.occasion.title) == .orderedAscending }
        case .type:
            return items.sorted {
                ($0.occasion.type.title, $0.date) < ($1.occasion.type.title, $1.date)
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("All occasions")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Theme.onSurface)
                            .accessibilityAddTraits(.isHeader)
                        Text("\(occasions.count) total")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.onSurfaceVariant)
                        Spacer()
                        Picker("View", selection: $showCalendar) {
                            Image(systemName: "list.bullet").tag(false)
                            Image(systemName: "calendar").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 96)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.onSurfaceVariant)
                        TextField("Search by name", text: $search)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.search)
                        if !search.isEmpty {
                            Button { search = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.onSurfaceVariant)
                            }
                            .accessibilityLabel("Clear search")
                        }
                    }
                    .padding(12)
                    .card()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(title: "All", symbol: nil, type: nil)
                            ForEach(OccasionType.allCases) { filterChip(title: $0.title, symbol: $0.symbol, type: $0) }
                        }
                    }

                    if occasions.isEmpty {
                        EmptyStateCard(
                            title: "No occasions yet",
                            message: "Add birthdays, anniversaries, or events so you never miss a day.",
                            actionTitle: "Add your first occasion"
                        ) { showForm = true }
                    } else if showCalendar {
                        calendar
                    } else {
                        list
                    }
                }
                .padding(.horizontal, Theme.pageMargin)
                .padding(.top, 12)
                .padding(.bottom, 96)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.backdrop)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Occasion.self) { OccasionDetailView(occasion: $0) }
            .overlay(alignment: .bottomTrailing) { AddButton { showForm = true } }
            .sheet(isPresented: $showForm) { OccasionFormView(occasion: nil, settings: settings) }
        }
    }

    // MARK: List

    @ViewBuilder private var list: some View {
        let items = sorted
        HStack {
            if sort == .date { SectionLabel("Grouped by month") }
            Spacer()
            Menu {
                Picker("Sort", selection: $sort) {
                    ForEach(Sort.allCases) { Text($0.rawValue).tag($0) }
                }
            } label: {
                Label(sort.rawValue, systemImage: "arrow.up.arrow.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.primary)
            }
        }
        if items.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass").font(.largeTitle).foregroundStyle(Theme.onSurfaceVariant)
                Text("No results").font(.headline).foregroundStyle(Theme.onSurface)
                Text("Try another name or clear your type filter.")
                    .font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        } else if sort == .date {
            let groups = Dictionary(grouping: items) { monthKey($0.date) }
            ForEach(groups.keys.sorted(), id: \.self) { key in
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(groups[key]!.first!.date.formatted(.dateTime.month(.wide).year()))
                    ForEach(groups[key]!) { row($0) }
                }
            }
        } else {
            VStack(spacing: 12) { ForEach(items) { row($0) } }
        }
    }

    private func monthKey(_ d: Date) -> Int {
        let c = Calendar.current.dateComponents([.year, .month], from: d)
        return (c.year ?? 0) * 100 + (c.month ?? 0)
    }

    private func row(_ item: Item) -> some View {
        let isPast = item.date < today
        return NavigationLink(value: item.occasion) {
            OccasionRow(occasion: item.occasion, date: item.date, today: today, showAge: settings.showAge, isPast: isPast)
        }
        .buttonStyle(.plain)
    }

    private func filterChip(title: String, symbol: String?, type: OccasionType?) -> some View {
        let on = filter == type
        return Button { filter = type } label: {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol) }
                Text(title)
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(on ? Theme.onPrimary : Theme.onSurfaceVariant)
            .background(on ? Theme.primary : Theme.containerLow, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.outline.opacity(on ? 0 : 0.7), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Calendar

    private var cal: Calendar { .current }

    private var monthItems: [Item] {
        filtered.compactMap { o in
            o.info.date.occurrence(inMonthOf: month).map { Item(occasion: o, date: $0) }
        }
        .sorted { $0.date < $1.date }
    }

    @ViewBuilder private var calendar: some View {
        let items = monthItems
        VStack(spacing: 12) {
            HStack {
                Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous month")
                Spacer()
                Text(month.formatted(.dateTime.month(.wide).year()))
                    .font(.headline).foregroundStyle(Theme.onSurface)
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next month")
            }
            .foregroundStyle(Theme.primary)

            let symbols = cal.veryShortWeekdaySymbols
            let ordered = Array(symbols[(cal.firstWeekday - 1)...] + symbols[..<(cal.firstWeekday - 1)])
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 6) {
                ForEach(Array(ordered.enumerated()), id: \.offset) { _, s in
                    Text(s).font(.caption2.weight(.semibold)).foregroundStyle(Theme.onSurfaceVariant)
                }
                ForEach(Array(gridDays().enumerated()), id: \.offset) { _, day in
                    dayCell(day, items: items)
                }
            }
        }
        .padding(16)
        .card()

        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("In \(month.formatted(.dateTime.month(.wide)))")
            if items.isEmpty {
                Text("Nothing this month.").font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
            } else {
                ForEach(items) { row($0) }
            }
        }
    }

    private func gridDays() -> [Int?] {
        let range = cal.range(of: .day, in: .month, for: month) ?? 1..<31
        let weekday = cal.component(.weekday, from: month)
        let lead = (weekday - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + range.map { Optional($0) }
    }

    private func dayCell(_ day: Int?, items: [Item]) -> some View {
        let todayParts = cal.dateComponents([.year, .month, .day], from: today)
        let monthParts = cal.dateComponents([.year, .month], from: month)
        let isToday = day == todayParts.day && monthParts.year == todayParts.year && monthParts.month == todayParts.month
        let types = day.map { d in items.filter { cal.component(.day, from: $0.date) == d }.map(\.occasion.type) } ?? []
        return VStack(spacing: 3) {
            Text(day.map(String.init) ?? "")
                .font(.subheadline.weight(isToday ? .bold : .regular))
                .monospacedDigit()
                .foregroundStyle(isToday ? Theme.onPrimary : Theme.onSurface)
                .frame(width: 30, height: 30)
                .background(isToday ? Theme.primary : .clear, in: Circle())
            HStack(spacing: 2) {
                ForEach(Array(Set(types)).sorted { $0.rawValue < $1.rawValue }, id: \.self) {
                    Circle().fill($0.accent).frame(width: 5, height: 5)
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(day == nil)
        .accessibilityLabel(types.isEmpty ? "" : "\(types.count) occasions")
    }

    private func shift(_ by: Int) {
        month = cal.date(byAdding: .month, value: by, to: month) ?? month
    }
}
