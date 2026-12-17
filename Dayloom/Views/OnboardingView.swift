import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationScheduler
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<2, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? Theme.primary : Theme.outline)
                            .frame(width: i == page ? 22 : 8, height: 8)
                    }
                }
                .accessibilityHidden(true)
                Spacer()
                LogoBadge(size: 36)
                Spacer()
                Button("Skip") { finish() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(.horizontal, Theme.pageMargin)
            .padding(.top, 12)

            TabView(selection: $page) {
                welcome.tag(0)
                permission.tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            footer
        }
        .background(Theme.backdrop)
        .animation(.easeOut(duration: 0.2), value: page)
    }

    // MARK: Pages

    private var welcome: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 8)
            VStack(spacing: 10) {
                sample(.birthday, "Mom's Birthday", "Turning 58 today", "Today", urgent: true)
                sample(.anniversary, "Maya & Leo", "5th anniversary", "in 2 days")
                sample(.other, "Kyoto Flight", "Sun, 27 Dec · Travel", "in 10 days")
            }
            VStack(spacing: 10) {
                Text("Never miss a special day")
                    .font(.system(size: 30, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.onSurface)
                Text("Keep birthdays, anniversaries, events, and trips in one calm place—with reminders timed the way you like.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            Spacer(minLength: 8)
        }
        .padding(.horizontal, Theme.pageMargin + 8)
    }

    private var permission: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 8)
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.primary)
                .frame(width: 96, height: 96)
                .background(Theme.container, in: Circle())
            VStack(spacing: 10) {
                Text("Get reminded before the day arrives")
                    .font(.system(size: 28, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.onSurface)
                Text("We'll send gentle alerts when you choose—a month ahead, a week ahead, the day before, or the morning of—so you have time for gifts and plans.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Dayloom").font(.caption.weight(.semibold))
                    Spacer()
                    Text("9:00 AM").font(.caption)
                }
                .foregroundStyle(Theme.onSurfaceVariant)
                Label("Mom's Birthday", systemImage: "birthday.cake.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.onSurface)
                Text("In 1 week (Sat, 3 Jun)").font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(16)
            .card()
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
        }
        .padding(.horizontal, Theme.pageMargin + 8)
    }

    private func sample(_ type: OccasionType, _ title: String, _ subtitle: String, _ badge: String, urgent: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(systemName: type.symbol).foregroundStyle(type.accent)
                .frame(width: 44, height: 44)
                .background(type.container, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.onSurface)
                Text(subtitle).font(.subheadline).foregroundStyle(Theme.onSurfaceVariant)
            }
            Spacer()
            Text(badge).font(.caption.weight(.semibold))
                .padding(.horizontal, 10).padding(.vertical, 4)
                .foregroundStyle(urgent ? type.onAccent : Theme.onSurfaceVariant)
                .background(urgent ? type.accent : Theme.container, in: Capsule())
        }
        .padding(14)
        .card()
        .accessibilityElement(children: .combine)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 12) {
            if page == 0 {
                primaryButton("Get started") { page = 1 }
            } else {
                primaryButton("Enable notifications") {
                    Task {
                        await notifications.requestAuthorization()
                        finish()
                    }
                }
                Button("Maybe later") { finish() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .padding(.vertical, 6)
            }
        }
        .padding(.horizontal, Theme.pageMargin + 8)
        .padding(.bottom, 24)
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .foregroundStyle(Theme.onPrimary)
                .background(Theme.primary, in: Capsule())
        }
    }

    private func finish() {
        settings.hasOnboarded = true
    }
}
