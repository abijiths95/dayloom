import SwiftData
import SwiftUI

struct UpcomingView: View {
    @Query private var occasions: [Occasion]
    @EnvironmentObject private var settings: AppSettings
    @State private var showForm = DebugFlags.showForm
    @State private var showContacts = false
    @State private var path: [Occasion] = []

    private var today: Date { Calendar.current.startOfDay(for: .now) }

    private struct Item: Identifiable {
        let occasion: Occasion
        let date: Date
        var id: String { occasion.uid }
    }

    private var items: [Item] {
        occasions
            .compactMap { o in o.info.date.nextOccurrence(onOrAfter: today).map { Item(occasion: o, date: $0) } }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        let items = items
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ScreenHeader(
                        subtitle: today.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)),
                        title: "Upcoming"
                    )

                    if items.isEmpty {
                        EmptyStateCard(
                            title: "No occasions yet",
                            message: "Add birthdays, anniversaries, or events so you never miss a day.",
                            actionTitle: "Add your first occasion"
                        ) { showForm = true }
                        Button("Import from Contacts") { showContacts = true }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.primary)
                            .frame(maxWidth: .infinity)
                    } else {
                        ForEach(UpcomingSection.allCases) { section in
                            let rows = items.filter { UpcomingSection.section(from: today, to: $0.date) == section }
                            if !rows.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    SectionLabel(section.title)
                                    ForEach(rows) { item in
                                        NavigationLink(value: item.occasion) {
                                            OccasionRow(
                                                occasion: item.occasion,
                                                date: item.date,
                                                today: today,
                                                showAge: settings.showAge,
                                                highlight: section == .today
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.pageMargin)
                .padding(.top, 12)
                .padding(.bottom, 96)
            }
            .background(Theme.backdrop)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Occasion.self) { OccasionDetailView(occasion: $0) }
            .task {
                guard DebugFlags.openDetail else { return }
                try? await Task.sleep(for: .seconds(1))
                if let o = items.first(where: { $0.occasion.title == "Dad's 60th" })?.occasion { path = [o] }
            }
            .overlay(alignment: .bottomTrailing) { AddButton { showForm = true } }
            .sheet(isPresented: $showForm) { OccasionFormView(occasion: nil, settings: settings) }
            .sheet(isPresented: $showContacts) { ContactsImportView() }
        }
    }
}
