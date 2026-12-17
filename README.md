# Dayloom

An iPhone app (iOS 17+) that keeps your birthdays, anniversaries, events and other occasions, and reminds you when you choose.

| Upcoming | All occasions | New occasion | Settings |
| --- | --- | --- | --- |
| <img src="docs/screenshots/upcoming.png" width="200" alt="Upcoming screen grouped by Today, This week, This month and Later"> | <img src="docs/screenshots/all.png" width="200" alt="All occasions list with search and type filters"> | <img src="docs/screenshots/new-occasion.png" width="200" alt="New occasion form with type, date and reminders"> | <img src="docs/screenshots/settings.png" width="200" alt="Settings with default reminders, import and backup"> |

The screenshots use sample data.

## Features

- Save occasions with a title, date, type (birthday, anniversary, event, other), optional year and notes.
- Choose any number of reminders per occasion: on the day, 1, 2 or 3 days before, 1 or 2 weeks before, 1 month before, or a custom amount of days, weeks or months.
- Set a default reminder time and default reminders for each type in Settings.
- Upcoming list grouped by Today, This week, This month and Later, plus an All occasions list with search, filters, sorting and a calendar view.
- Age or anniversary count shown when the year is known (can be turned off).
- Light, dark or system appearance.
- Import birthdays, anniversaries and other dates from Contacts (Settings, or the empty Upcoming screen). You choose which to add. Anything already in the app is marked "Added", so importing again never duplicates. A year that is missing or a placeholder in Contacts is treated as unknown. Contacts access is read-only and nothing leaves the phone.
- Home Screen widget (small, medium and large) showing your next occasions with countdowns. Add it by long-pressing the Home Screen, tapping +, and choosing Dayloom. It refreshes whenever the app changes your occasions and again each night.
- Backup and restore from Settings (see below).
- Everything is stored on the device. Reminders are local notifications, so no account or network is needed.

## How reminders work

Each reminder is a calendar-based local notification. Yearly occasions schedule their next two occurrences. iOS allows 64 pending notifications, so the soonest 64 are kept and the schedule is rebuilt every time the app becomes active.

## Backup and restore

Occasions live only on the phone, so deleting the app deletes them. Use the **Backup & restore** section in Settings:

- **Choose folder**: pick a folder in the Files app, ideally in iCloud Drive. Dayloom saves `Dayloom-Backup.json` there once a day (when the app opens or leaves the screen) and again whenever you add an occasion. Each backup replaces the previous file. An empty app never overwrites a good backup.
- **Back up now**: saves immediately.
- **Export**: saves a copy to any location you choose.
- **Import**: shows the backup date and number of occasions, then adds only the occasions that aren't already in the app (matched by id). Nothing is overwritten or duplicated, and reminders are rescheduled afterwards. Malformed entries in a file are skipped.

## Build

Requirements: Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
open Dayloom.xcodeproj
```

Run the tests:

```sh
xcodebuild test -project Dayloom.xcodeproj -scheme Dayloom \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

`Dayloom.xcodeproj` is generated from `project.yml` and is not committed.

## Debug launch arguments (DEBUG builds only)

`-seedDemo`, `-tab N`, `-showForm YES`, `-openDetail YES`, `-showCalendar YES`.

## Not included yet

- Appearance customisation from the design.
