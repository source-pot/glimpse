# Event Notifications — Design

## Goal

Give the user a heads-up notification 10, 5, and 1 minute(s) before each timed calendar event of the day.

## User decisions (captured during brainstorming)

- **Duplication with existing alarms:** Always fire Glimpse notifications. The user manages their own reminders elsewhere and has deliberately avoided setting them.
- **Notification content:** Minimal body — `"{title} starts in {n} minute(s)"`. Tapping the notification opens the event in Google Calendar using the same logic as tapping a row in the event list.
- **Mid-day changes:** Respond to edits, deletes, and additions in real time via `EKEventStoreChanged` plus the existing 5-minute refresh tick.
- **All-day events:** Skipped. 10/5/1-minute warnings do not apply.
- **Permissions:** Request notification authorization at launch, immediately after calendar access.
- **Last-minute safety net:** Re-verify the event against EventKit at fire time and drop the notification if the event has been deleted or moved.

## Architecture

Notification logic lives in a new `NotificationScheduler` type alongside `CalendarService`. `AppDelegate` owns a single instance and drives it.

### New file: `Sources/Glimpse/NotificationScheduler.swift`

Responsibilities:

- Request notification authorization at launch.
- Maintain `[String: DispatchSourceTimer]` keyed by `"\(eventID).\(minutesBefore)"`.
- Expose `rescheduleAll(for events: [CalendarEvent])` — cancels all current timers and creates fresh ones for each timed event's 10/5/1-minute markers, skipping any marker already in the past.
- Each timer's fire handler (on main queue):
  1. Look up the event via `EKEventStore.event(withIdentifier: eventID)`.
  2. Drop the notification if the event is `nil`, now `isAllDay`, or its `startDate` has shifted outside a ±30-second tolerance around the expected marker time.
  3. Otherwise post a `UNNotificationRequest` with `trigger: nil` (immediate delivery), body `"{title} starts in {n} minute(s)"`, and `userInfo["calendarItemExternalID"]` for click-through.
  4. Remove the timer from the dictionary.

### Modified: `Sources/Glimpse/AppDelegate.swift`

- Instantiate `NotificationScheduler` wired to the shared `EKEventStore` used by `CalendarService`.
- After `calendarService.requestAccess()` completes, call `notificationScheduler.requestAuthorization()`.
- Set `UNUserNotificationCenter.current().delegate = self`.
- Observe `.EKEventStoreChanged` via `NotificationCenter`; on fire, call `calendarService.fetchTodayEvents()` followed by `notificationScheduler.rescheduleAll(for:)`.
- Extend the existing 5-minute refresh tick to call `rescheduleAll` after `fetchTodayEvents`.
- Implement `userNotificationCenter(_:didReceive:withCompletionHandler:)` to open the Google Calendar day view for the stored `calendarItemExternalID`.

### Refactor: shared URL helper

`TimedEventRow.swift` currently builds the Google Calendar day-view URL inline. Extract this into a small `GoogleCalendarURL.dayView(for:)` helper so the row tap and the notification tap share one implementation. Scope is limited to this extraction.

## Data flow

```
Launch
  → CalendarService.requestAccess()
  → NotificationScheduler.requestAuthorization()
  → fetchTodayEvents() → rescheduleAll()

Every 5 minutes (existing refresh timer)
  → fetchTodayEvents() → rescheduleAll()

EKEventStoreChanged posted by EventKit
  → fetchTodayEvents() → rescheduleAll()

DispatchSourceTimer fires at a marker time
  → re-verify event exists / still timed / still at expected start
  → if valid: post UNNotificationRequest (immediate)
  → if invalid: drop silently

User taps notification
  → AppDelegate opens Google Calendar day view via GoogleCalendarURL.dayView(for:)
```

## Scheduling rules

- Operates on `CalendarService.timedEvents` only. All-day events are excluded.
- For each event, schedule up to three timers at `startDate - 10min`, `startDate - 5min`, `startDate - 1min`.
- Skip any marker whose fire time is `<= Date()`.
- Identifier format: `"glimpse.\(event.id).\(minutesBefore)"`. Prefix ensures we never cancel notifications we don't own.
- Singular/plural handled in body text (`"1 minute"` vs `"10 minutes"`).

## Sleep behaviour

If the Mac sleeps through a marker time, the `DispatchSourceTimer` fires immediately on wake. The re-verification step catches the stale case — if the event has already started, the timer handler drops the notification rather than posting a misleading "starts in 10 minutes" banner. This is correct for a glance app: late alerts are worse than silence.

## Error handling

- Notification auth denied → log once, `rescheduleAll` becomes a no-op. App continues to function as a viewer.
- Errors from `UNUserNotificationCenter.add` → logged, non-fatal.
- No retries, no fallback notification paths.

## Testing

New test file `Tests/GlimpseTests/NotificationSchedulerTests.swift`:

- Given fixture `CalendarEvent`s and a fixed "now", assert the expected set of identifiers and fire dates is produced.
- All-day fixtures produce zero timers.
- Markers in the past are skipped.
- Inject the notification center and event-lookup via a small protocol so tests don't touch the real `UNUserNotificationCenter` or `EKEventStore`.

No UI test for the banner itself.

## Info.plist

No changes required. `UserNotifications` does not need a usage-description string.

## Out of scope

- Configurable notification intervals.
- Per-calendar filtering.
- Sound/attachment customisation.
- Snooze or dismiss actions on the banner.
