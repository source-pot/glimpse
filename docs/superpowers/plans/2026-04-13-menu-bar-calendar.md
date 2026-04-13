# Menu Bar Calendar Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a native macOS menu bar app that shows today's calendar events from EventKit, with a live countdown in the menu bar and a popover showing the day's schedule.

**Architecture:** Swift Package Manager executable that creates an NSApplication agent app (no dock icon). Uses NSStatusItem for the menu bar, NSPopover with SwiftUI content for the event list, and EventKit for calendar data. A build script assembles the .app bundle with the required Info.plist.

**Tech Stack:** Swift 6.2, SwiftUI, AppKit (NSStatusItem/NSPopover), EventKit, Swift Package Manager

---

## File Structure

```
CalendarBar/
├── Package.swift                          # SPM manifest
├── Sources/
│   └── CalendarBar/
│       ├── main.swift                     # App entry point — NSApplication setup
│       ├── AppDelegate.swift              # NSStatusItem + NSPopover management
│       ├── CalendarService.swift          # EventKit wrapper — fetch/filter events
│       ├── StatusItemManager.swift        # Menu bar text countdown logic
│       ├── EventListView.swift            # SwiftUI popover content
│       ├── AllDayEventView.swift          # SwiftUI all-day pill components
│       ├── TimedEventRow.swift            # SwiftUI timed event row component
│       ├── EmptyStateView.swift           # SwiftUI empty state
│       └── Models.swift                   # CalendarEvent data model
├── Tests/
│   └── CalendarBarTests/
│       ├── CalendarServiceTests.swift     # Event filtering/sorting tests
│       ├── StatusItemManagerTests.swift   # Countdown text formatting tests
│       └── ModelsTests.swift              # Model logic tests
├── scripts/
│   └── build-app.sh                       # Assembles .app bundle from swift build output
├── Info.plist                             # App metadata, LSUIElement, calendar usage description
└── .gitignore
```

---

### Task 1: Project Scaffold

**Files:**
- Create: `Package.swift`
- Create: `Sources/CalendarBar/main.swift`
- Create: `Info.plist`
- Create: `.gitignore`

- [ ] **Step 1: Initialize git repo**

```bash
cd /Users/robwatson/Developer/calendar-integration
git init
```

- [ ] **Step 2: Create .gitignore**

Create `.gitignore`:

```
.build/
.swiftpm/
*.app
.superpowers/
.DS_Store
```

- [ ] **Step 3: Create Package.swift**

Create `Package.swift`:

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CalendarBar",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "CalendarBar",
            path: "Sources/CalendarBar",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("EventKit"),
                .linkedFramework("SwiftUI"),
            ]
        ),
        .testTarget(
            name: "CalendarBarTests",
            dependencies: ["CalendarBar"],
            path: "Tests/CalendarBarTests"
        ),
    ]
)
```

- [ ] **Step 4: Create minimal main.swift**

Create `Sources/CalendarBar/main.swift`:

```swift
import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let delegate = AppDelegate()
app.delegate = delegate
app.run()
```

Create `Sources/CalendarBar/AppDelegate.swift` (minimal placeholder to compile):

```swift
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("CalendarBar launched")
    }
}
```

- [ ] **Step 5: Create Info.plist**

Create `Info.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>CalendarBar</string>
    <key>CFBundleIdentifier</key>
    <string>uk.co.raviga.calendarbar</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>CalendarBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSCalendarsUsageDescription</key>
    <string>CalendarBar needs access to your calendars to display today's events in the menu bar.</string>
</dict>
</plist>
```

- [ ] **Step 6: Build to verify compilation**

```bash
cd /Users/robwatson/Developer/calendar-integration
swift build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 7: Commit**

```bash
git add Package.swift Sources/ Info.plist .gitignore
git commit -m "feat: project scaffold with SPM, minimal app delegate, Info.plist"
```

---

### Task 2: Data Model and CalendarService

**Files:**
- Create: `Sources/CalendarBar/Models.swift`
- Create: `Sources/CalendarBar/CalendarService.swift`
- Create: `Tests/CalendarBarTests/CalendarServiceTests.swift`
- Create: `Tests/CalendarBarTests/ModelsTests.swift`

- [ ] **Step 1: Write the CalendarEvent model**

Create `Sources/CalendarBar/Models.swift`:

```swift
import Foundation
import EventKit

struct CalendarEvent: Identifiable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let calendarColor: CGColor?
    let calendarItemExternalID: String?

    init(from ekEvent: EKEvent) {
        self.id = ekEvent.eventIdentifier
        self.title = ekEvent.title ?? "Untitled"
        self.startDate = ekEvent.startDate
        self.endDate = ekEvent.endDate
        self.isAllDay = ekEvent.isAllDay
        self.calendarColor = ekEvent.calendar.cgColor
        self.calendarItemExternalID = ekEvent.calendarItemExternalIdentifier
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        calendarColor: CGColor? = nil,
        calendarItemExternalID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.calendarColor = calendarColor
        self.calendarItemExternalID = calendarItemExternalID
    }
}
```

- [ ] **Step 2: Write model tests**

Create `Tests/CalendarBarTests/ModelsTests.swift`:

```swift
import Testing
import Foundation
@testable import CalendarBar

@Test func testCalendarEventInitFromValues() {
    let start = Date()
    let end = start.addingTimeInterval(3600)
    let event = CalendarEvent(
        title: "Stand up",
        startDate: start,
        endDate: end,
        isAllDay: false
    )
    #expect(event.title == "Stand up")
    #expect(event.isAllDay == false)
    #expect(event.startDate == start)
    #expect(event.endDate == end)
}

@Test func testAllDayEvent() {
    let event = CalendarEvent(
        title: "Team offsite",
        startDate: Date(),
        endDate: Date(),
        isAllDay: true
    )
    #expect(event.isAllDay == true)
}
```

- [ ] **Step 3: Run model tests**

```bash
swift test --filter ModelsTests
```

Expected: All tests pass.

- [ ] **Step 4: Write CalendarService**

Create `Sources/CalendarBar/CalendarService.swift`:

```swift
import EventKit
import Foundation

@MainActor
final class CalendarService: ObservableObject {
    private let store = EKEventStore()
    @Published var allDayEvents: [CalendarEvent] = []
    @Published var timedEvents: [CalendarEvent] = []
    @Published var accessGranted = false

    func requestAccess() async {
        do {
            let granted = try await store.requestFullAccessToEvents()
            accessGranted = granted
            if granted {
                fetchTodayEvents()
            }
        } catch {
            accessGranted = false
        }
    }

    func fetchTodayEvents() {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return }

        let predicate = store.predicateForEvents(withStart: startOfDay, end: endOfDay, calendars: nil)
        let ekEvents = store.events(matching: predicate)

        let allEvents = ekEvents.map { CalendarEvent(from: $0) }

        allDayEvents = allEvents
            .filter { $0.isAllDay }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

        timedEvents = allEvents
            .filter { !$0.isAllDay }
            .sorted { $0.startDate < $1.startDate }
    }

    func nextUpcomingEvent() -> CalendarEvent? {
        let now = Date()
        return timedEvents.first { $0.endDate > now }
    }
}
```

- [ ] **Step 5: Write CalendarService filtering tests**

Create `Tests/CalendarBarTests/CalendarServiceTests.swift`:

```swift
import Testing
import Foundation
@testable import CalendarBar

// Test the sorting/filtering logic directly on arrays of CalendarEvent
// (We can't test EKEventStore without a real calendar, but we can test the logic)

@Test func testTimedEventsSortByStartDate() {
    let now = Date()
    let event1 = CalendarEvent(title: "Later", startDate: now.addingTimeInterval(7200), endDate: now.addingTimeInterval(10800), isAllDay: false)
    let event2 = CalendarEvent(title: "Earlier", startDate: now.addingTimeInterval(3600), endDate: now.addingTimeInterval(5400), isAllDay: false)

    let sorted = [event1, event2].sorted { $0.startDate < $1.startDate }
    #expect(sorted[0].title == "Earlier")
    #expect(sorted[1].title == "Later")
}

@Test func testSplitAllDayFromTimed() {
    let now = Date()
    let allDay = CalendarEvent(title: "Holiday", startDate: now, endDate: now, isAllDay: true)
    let timed = CalendarEvent(title: "Meeting", startDate: now, endDate: now.addingTimeInterval(3600), isAllDay: false)
    let events = [allDay, timed]

    let allDayEvents = events.filter { $0.isAllDay }
    let timedEvents = events.filter { !$0.isAllDay }

    #expect(allDayEvents.count == 1)
    #expect(allDayEvents[0].title == "Holiday")
    #expect(timedEvents.count == 1)
    #expect(timedEvents[0].title == "Meeting")
}

@Test func testNextUpcomingEventSkipsPast() {
    let now = Date()
    let pastEvent = CalendarEvent(title: "Done", startDate: now.addingTimeInterval(-7200), endDate: now.addingTimeInterval(-3600), isAllDay: false)
    let currentEvent = CalendarEvent(title: "Current", startDate: now.addingTimeInterval(-1800), endDate: now.addingTimeInterval(1800), isAllDay: false)
    let futureEvent = CalendarEvent(title: "Next", startDate: now.addingTimeInterval(3600), endDate: now.addingTimeInterval(7200), isAllDay: false)

    let events = [pastEvent, currentEvent, futureEvent]
    let next = events.first { $0.endDate > now }

    #expect(next?.title == "Current")
}

@Test func testNoUpcomingEventsReturnsNil() {
    let now = Date()
    let pastEvent = CalendarEvent(title: "Done", startDate: now.addingTimeInterval(-7200), endDate: now.addingTimeInterval(-3600), isAllDay: false)
    let events = [pastEvent]
    let next = events.first { $0.endDate > now }

    #expect(next == nil)
}
```

- [ ] **Step 6: Run all tests**

```bash
swift test
```

Expected: All tests pass.

- [ ] **Step 7: Commit**

```bash
git add Sources/CalendarBar/Models.swift Sources/CalendarBar/CalendarService.swift Tests/
git commit -m "feat: CalendarEvent model and CalendarService with EventKit integration"
```

---

### Task 3: StatusItemManager — Countdown Text

**Files:**
- Create: `Sources/CalendarBar/StatusItemManager.swift`
- Create: `Tests/CalendarBarTests/StatusItemManagerTests.swift`

- [ ] **Step 1: Write countdown formatting tests**

Create `Tests/CalendarBarTests/StatusItemManagerTests.swift`:

```swift
import Testing
import Foundation
@testable import CalendarBar

@Test func testCountdownMinutesOnly() {
    let text = StatusItemManager.countdownText(
        for: "Stand up",
        timeUntil: 23 * 60 // 23 minutes
    )
    #expect(text == "🗓 Stand up in 23m")
}

@Test func testCountdownHoursAndMinutes() {
    let text = StatusItemManager.countdownText(
        for: "3 Amigos",
        timeUntil: 75 * 60 // 1h 15m
    )
    #expect(text == "🗓 3 Amigos in 1h 15m")
}

@Test func testCountdownExactHour() {
    let text = StatusItemManager.countdownText(
        for: "Planning",
        timeUntil: 120 * 60 // 2h 0m
    )
    #expect(text == "🗓 Planning in 2h")
}

@Test func testCountdownLessThanOneMinute() {
    let text = StatusItemManager.countdownText(
        for: "Stand up",
        timeUntil: 30 // 30 seconds
    )
    #expect(text == "🗓 Stand up in <1m")
}

@Test func testCurrentlyHappening() {
    let text = StatusItemManager.countdownText(
        for: "Stand up",
        timeUntil: 0
    )
    #expect(text == "🗓 Stand up (now)")
}

@Test func testNoMoreEvents() {
    let text = StatusItemManager.noMoreEventsText()
    #expect(text == "🗓 No more events")
}

@Test func testNoEventsToday() {
    let text = StatusItemManager.noEventsTodayText()
    #expect(text == "🗓 No events today")
}
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
swift test --filter StatusItemManagerTests
```

Expected: FAIL — `StatusItemManager` not found.

- [ ] **Step 3: Implement StatusItemManager**

Create `Sources/CalendarBar/StatusItemManager.swift`:

```swift
import AppKit
import Combine

@MainActor
final class StatusItemManager {
    private let statusItem: NSStatusItem
    private var timer: Timer?
    private var calendarService: CalendarService

    init(calendarService: CalendarService) {
        self.calendarService = calendarService
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateMenuBarText()
    }

    var button: NSStatusBarButton? {
        statusItem.button
    }

    func startUpdating() {
        updateMenuBarText()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateMenuBarText()
            }
        }
    }

    func stopUpdating() {
        timer?.invalidate()
        timer = nil
    }

    func updateMenuBarText() {
        let now = Date()

        guard let nextEvent = calendarService.nextUpcomingEvent() else {
            let hasAnyEvents = !calendarService.timedEvents.isEmpty || !calendarService.allDayEvents.isEmpty
            statusItem.button?.title = hasAnyEvents
                ? Self.noMoreEventsText()
                : Self.noEventsTodayText()
            return
        }

        if nextEvent.startDate <= now {
            statusItem.button?.title = Self.countdownText(for: nextEvent.title, timeUntil: 0)
        } else {
            let seconds = nextEvent.startDate.timeIntervalSince(now)
            statusItem.button?.title = Self.countdownText(for: nextEvent.title, timeUntil: seconds)
        }
    }

    // MARK: - Text formatting (static for testability)

    static func countdownText(for title: String, timeUntil seconds: TimeInterval) -> String {
        if seconds <= 0 {
            return "🗓 \(title) (now)"
        }

        if seconds < 60 {
            return "🗓 \(title) in <1m"
        }

        let totalMinutes = Int(round(seconds / 60))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours == 0 {
            return "🗓 \(title) in \(minutes)m"
        } else if minutes == 0 {
            return "🗓 \(title) in \(hours)h"
        } else {
            return "🗓 \(title) in \(hours)h \(minutes)m"
        }
    }

    static func noMoreEventsText() -> String {
        "🗓 No more events"
    }

    static func noEventsTodayText() -> String {
        "🗓 No events today"
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
swift test --filter StatusItemManagerTests
```

Expected: All tests pass.

- [ ] **Step 5: Commit**

```bash
git add Sources/CalendarBar/StatusItemManager.swift Tests/CalendarBarTests/StatusItemManagerTests.swift
git commit -m "feat: StatusItemManager with countdown text formatting"
```

---

### Task 4: SwiftUI Popover Views

**Files:**
- Create: `Sources/CalendarBar/AllDayEventView.swift`
- Create: `Sources/CalendarBar/TimedEventRow.swift`
- Create: `Sources/CalendarBar/EmptyStateView.swift`
- Create: `Sources/CalendarBar/EventListView.swift`

- [ ] **Step 1: Create AllDayEventView**

Create `Sources/CalendarBar/AllDayEventView.swift`:

```swift
import SwiftUI

struct AllDayEventView: View {
    let event: CalendarEvent

    var body: some View {
        Text(event.title)
            .font(.system(size: 13))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(pillColor.opacity(0.2))
            .foregroundColor(pillColor)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }

    private var pillColor: Color {
        if let cgColor = event.calendarColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
}
```

- [ ] **Step 2: Create TimedEventRow**

Create `Sources/CalendarBar/TimedEventRow.swift`:

```swift
import SwiftUI

struct TimedEventRow: View {
    let event: CalendarEvent
    let isAlternate: Bool

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var body: some View {
        HStack(spacing: 8) {
            Text(Self.timeFormatter.string(from: event.startDate))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.accentColor)
                .monospacedDigit()

            Text("→")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.5))

            Text(Self.timeFormatter.string(from: event.endDate))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.accentColor)
                .monospacedDigit()

            Text(event.title)
                .font(.system(size: 14))
                .foregroundColor(.primary)
                .padding(.leading, 4)

            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(isAlternate ? Color.primary.opacity(0.04) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
    }
}
```

- [ ] **Step 3: Create EmptyStateView**

Create `Sources/CalendarBar/EmptyStateView.swift`:

```swift
import SwiftUI

struct EmptyStateView: View {
    var body: some View {
        Text("No events today")
            .font(.system(size: 14))
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, minHeight: 80)
    }
}
```

- [ ] **Step 4: Create EventListView**

Create `Sources/CalendarBar/EventListView.swift`:

```swift
import SwiftUI
import AppKit

struct EventListView: View {
    @ObservedObject var calendarService: CalendarService

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, d MMMM"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Date header
            Text(Self.dateFormatter.string(from: Date()).uppercased())
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .tracking(0.5)
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 12)

            if calendarService.allDayEvents.isEmpty && calendarService.timedEvents.isEmpty {
                EmptyStateView()
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
            } else {
                // All-day events
                if !calendarService.allDayEvents.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(calendarService.allDayEvents) { event in
                            AllDayEventView(event: event)
                                .onTapGesture { openEvent(event) }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)

                    Divider()
                        .padding(.horizontal, 18)
                        .padding(.bottom, 6)
                }

                // Timed events
                VStack(spacing: 2) {
                    ForEach(Array(calendarService.timedEvents.enumerated()), id: \.element.id) { index, event in
                        TimedEventRow(event: event, isAlternate: index % 2 == 0)
                            .onTapGesture { openEvent(event) }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 16)
            }
        }
        .frame(width: 360)
    }

    private func openEvent(_ event: CalendarEvent) {
        if let externalID = event.calendarItemExternalID,
           let url = URL(string: "https://calendar.google.com/calendar/event?eid=\(externalID)") {
            NSWorkspace.shared.open(url)
        } else {
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy/MM/dd"
            let dateStr = dateFormatter.string(from: event.startDate)
            if let url = URL(string: "https://calendar.google.com/calendar/r/day/\(dateStr)") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}
```

- [ ] **Step 5: Build to verify compilation**

```bash
swift build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 6: Commit**

```bash
git add Sources/CalendarBar/AllDayEventView.swift Sources/CalendarBar/TimedEventRow.swift Sources/CalendarBar/EmptyStateView.swift Sources/CalendarBar/EventListView.swift
git commit -m "feat: SwiftUI popover views — event list, all-day pills, timed rows, empty state"
```

---

### Task 5: Wire Up AppDelegate — Popover and Refresh

**Files:**
- Modify: `Sources/CalendarBar/AppDelegate.swift`

- [ ] **Step 1: Implement full AppDelegate**

Replace contents of `Sources/CalendarBar/AppDelegate.swift`:

```swift
import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItemManager: StatusItemManager?
    private let calendarService = CalendarService()
    private let popover = NSPopover()
    private var refreshTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemManager = StatusItemManager(calendarService: calendarService)

        popover.contentSize = NSSize(width: 360, height: 200)
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: EventListView(calendarService: calendarService)
        )

        statusItemManager?.button?.action = #selector(togglePopover)
        statusItemManager?.button?.target = self

        Task {
            await calendarService.requestAccess()
            statusItemManager?.startUpdating()
        }

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.calendarService.fetchTodayEvents()
                self?.statusItemManager?.updateMenuBarText()
            }
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItemManager?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            calendarService.fetchTodayEvents()
            statusItemManager?.updateMenuBarText()

            popover.contentViewController = NSHostingController(
                rootView: EventListView(calendarService: calendarService)
            )
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        statusItemManager?.stopUpdating()
        refreshTimer?.invalidate()
    }
}
```

- [ ] **Step 2: Build to verify compilation**

```bash
swift build
```

Expected: BUILD SUCCEEDED

- [ ] **Step 3: Commit**

```bash
git add Sources/CalendarBar/AppDelegate.swift
git commit -m "feat: wire up AppDelegate with popover, refresh timer, and EventKit access"
```

---

### Task 6: Build Script and .app Bundle

**Files:**
- Create: `scripts/build-app.sh`

- [ ] **Step 1: Create build script**

Create `scripts/build-app.sh`:

```bash
#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="CalendarBar"
BUILD_DIR="$PROJECT_DIR/.build/release"
APP_BUNDLE="$PROJECT_DIR/$APP_NAME.app"

echo "Building $APP_NAME..."
cd "$PROJECT_DIR"
swift build -c release

echo "Creating app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$PROJECT_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

echo "Done: $APP_BUNDLE"
echo "Run with: open $APP_BUNDLE"
```

- [ ] **Step 2: Make executable and test**

```bash
chmod +x scripts/build-app.sh
scripts/build-app.sh
```

Expected: Builds successfully and creates `CalendarBar.app`.

- [ ] **Step 3: Run the app**

```bash
open CalendarBar.app
```

Expected: macOS prompts for calendar access. After granting, the menu bar shows the countdown text and clicking it opens the popover with today's events.

- [ ] **Step 4: Commit**

```bash
git add scripts/build-app.sh
git commit -m "feat: build script to assemble .app bundle from SPM output"
```

---

### Task 7: Manual Testing and Polish

- [ ] **Step 1: Test with real calendar data**

Open the app and verify:
- Menu bar shows countdown to next event (e.g., "🗓 Stand up in 23m")
- Clicking the menu bar icon opens the popover
- Date header shows today's date in uppercase
- All-day events appear as colored pills at the top
- Timed events appear in banded rows with arrow separator
- Clicking an event opens it in the browser
- Clicking outside the popover dismisses it
- After 5 minutes, events refresh automatically

- [ ] **Step 2: Test empty state**

Temporarily test on a day with no events, or wait until all events have passed. Verify:
- Popover shows "No events today"
- Menu bar shows "🗓 No events today"

- [ ] **Step 3: Test appearance modes**

Toggle System Settings → Appearance between Light and Dark. Verify the popover adapts automatically.

- [ ] **Step 4: Fix any issues found during testing**

Address any visual or functional issues discovered.

- [ ] **Step 5: Final commit**

```bash
git add -A
git commit -m "polish: adjustments from manual testing"
```
