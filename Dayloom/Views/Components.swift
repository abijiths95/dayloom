import SwiftUI

// MARK: - Header

struct ScreenHeader: View {
    var subtitle: String?
    let title: String

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                if let subtitle {
                    Text(subtitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .monospacedDigit()
                }
                Text(title)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.onSurface)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer()
            LogoBadge(size: 44)
        }
    }
}

struct LogoBadge: View {
    var size: CGFloat = 44

    var body: some View {
        Image("LogoMark")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .strokeBorder(.white.opacity(0.4), lineWidth: 1)
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Floating add button

struct AddButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.onPrimary)
                .frame(width: 58, height: 58)
                .background(Theme.primary, in: Circle())
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
        }
        .accessibilityLabel("Add occasion")
        .padding(.trailing, Theme.pageMargin)
        .padding(.bottom, 12)
    }
}

// MARK: - Occasion row

struct OccasionRow: View {
    let occasion: Occasion
    let date: Date
    let today: Date
    var showAge: Bool = true
    var highlight: Bool = false
    var isPast: Bool = false

    private var info: OccasionInfo { occasion.info }
    private var type: OccasionType { occasion.type }
    private var days: Int { Countdown.days(from: today, to: date) }
    private var urgent: Bool { !isPast && days <= 1 }
    private var badge: String { isPast ? "Past" : Countdown.badge(from: today, to: date) }

    private var subtitle: String {
        let when = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return "\(when) · \(info.detail(on: date, showAge: showAge))"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.symbol)
                .font(.system(size: highlight ? 22 : 19, weight: .semibold))
                .foregroundStyle(type.accent)
                .frame(width: highlight ? 50 : 44, height: highlight ? 50 : 44)
                .background(
                    highlight ? Theme.card.opacity(0.85) : type.container,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(occasion.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(highlight ? type.onContainer : Theme.onSurface)
                    .lineLimit(2)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(highlight ? type.onContainer : Theme.onSurfaceVariant)
                    .monospacedDigit()
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(badge)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .foregroundStyle(urgent ? type.onAccent : Theme.onSurfaceVariant)
                    .background(urgent ? type.accent : Theme.container.opacity(0.9), in: Capsule())
                Label("\(occasion.offsets.count)", systemImage: "bell")
                    .labelStyle(.titleAndIcon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(highlight ? type.onContainer : Theme.onSurfaceVariant)
                    .monospacedDigit()
            }
        }
        .padding(16)
        .card(tint: highlight ? type.container.opacity(0.8) : nil)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(occasion.title), \(subtitle), \(badge), \(occasion.offsets.count) reminders")
    }
}

// MARK: - Empty state

struct EmptyStateCard: View {
    let title: String
    let message: String
    var actionTitle: String?
    var actionSymbol: String? = "plus"
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            LogoBadge(size: 64)
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.onSurface)
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.onSurfaceVariant)
            if let actionTitle, let action {
                Button(action: action) {
                    Group {
                        if let actionSymbol { Label(actionTitle, systemImage: actionSymbol) } else { Text(actionTitle) }
                    }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .foregroundStyle(Theme.onPrimary)
                        .background(Theme.primary, in: Capsule())
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .card()
    }
}

// MARK: - Flow layout (wrapping chips)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, width: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            width = max(width, x - spacing)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Reminder chips

struct ReminderChips: View {
    @Binding var selected: [ReminderOffset]
    @State private var showCustom = false

    private var options: [ReminderOffset] { (ReminderOffset.presets + selected).tidied }

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(options) { offset in
                let isOn = selected.contains(offset)
                Button {
                    toggle(offset)
                } label: {
                    Text(offset.label)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(isOn ? Theme.onPrimary : Theme.onSurfaceVariant)
                        .background(isOn ? Theme.primary : Theme.containerLow, in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.outline.opacity(isOn ? 0 : 0.7), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
            Button {
                showCustom = true
            } label: {
                Label("Custom", systemImage: "plus")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .foregroundStyle(Theme.primary)
                    .overlay(Capsule().strokeBorder(Theme.primary.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showCustom) {
            CustomReminderSheet { offset in
                selected = (selected + [offset]).tidied
            }
            .presentationDetents([.height(320)])
        }
    }

    private func toggle(_ offset: ReminderOffset) {
        if selected.contains(offset) {
            selected.removeAll { $0 == offset }
        } else {
            selected = (selected + [offset]).tidied
        }
    }
}

struct CustomReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onAdd: (ReminderOffset) -> Void

    @State private var value = 3
    @State private var unit: ReminderOffset.Unit = .day

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $value, in: 1...90) {
                        Text("\(value) \(unit.noun(for: value)) before")
                            .monospacedDigit()
                    }
                    Picker("Unit", selection: $unit) {
                        ForEach(ReminderOffset.Unit.allCases) { Text($0.rawValue.capitalized + "s").tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Custom reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(ReminderOffset(value: value, unit: unit))
                        dismiss()
                    }
                }
            }
        }
    }
}
