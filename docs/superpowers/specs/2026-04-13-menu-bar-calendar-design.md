# Menu Bar Calendar Integration — Design Spec

## Overview

A native macOS menu bar app that shows today's Google Calendar events. Clicking the menu bar icon opens a popover with the day's schedule. The menu bar itself displays a live countdown to the next upcoming event.

The app reads from macOS EventKit (locally synced calendar data) — no Google API credentials or OAuth2 setup required. The user's Google account `robw@raviga.co.uk` is already configured in macOS Internet Accounts with Calendar sync enabled.

## Technology

- **Language:** Swift
- **UI framework:** SwiftUI (for popover content)
- **Menu bar:** `NSStatusItem` with `NSStatusBarButton`
- **Popover:** `NSPopover` (dismisses on click-elsewhere)
- **Calendar access:** EventKit (`EKEventStore`)
- **Build system:** Xcode / Swift Package Manager
- **Target:** macOS 13+ (Ventura)

## Menu Bar Icon

The menu bar displays text showing a countdown to the next upcoming event:

- **Format:** `"🗓 Stand up in 23m"` or `"🗓 3 Amigos in 1h 15m"`
- **Updates every 60 seconds** to keep the countdown current
- **When an event is currently happening:** `"🗓 Stand up (now)"`
- **When no more events today:** `"🗓 No more events"`
- **When no events at all today:** `"🗓 No events today"`

Clicking the icon toggles the popover open/closed.

## Popover Layout

The popover auto-sizes to fit all events (no scrolling). It contains:

### 1. Date Header

Uppercase, muted text:
```
SUNDAY, 13 APRIL
```

### 2. All-Day Events Section (if any exist)

Displayed as colored pill-style labels at the top. Each pill's background tint reflects the calendar color from EventKit. Separated from timed events by a horizontal divider line.

Example:
```
[Team offsite day 2]    (tinted blue)
[Sarah's birthday]      (tinted pink)
───────────────────────
```

### 3. Timed Events List

Banded rows with alternating backgrounds. Each row contains:
```
START_TIME → END_TIME    Event Title
```

- Times displayed in accent color (blue/teal)
- Arrow separator between start and end time
- Event title in primary text color
- Alternating row backgrounds for visual rhythm

Example:
```
09:00 → 09:15    Stand up
10:30 → 11:15    3 Amigos
11:30 → 12:00    Fortnightly catchup with Tom
```

### 4. Empty State

When there are no events for the day (or no remaining events):
```
No events today
```

Centered, muted text.

### 5. Click Behavior

Clicking any event row opens that event in the default browser. The app constructs a Google Calendar event URL using the event's `calendarItemExternalIdentifier` from EventKit. If the URL can't be constructed, fall back to opening Google Calendar's day view for today.

## Appearance

Follows macOS system appearance (dark/light mode) automatically. The popover adapts its colors to match the current system setting.

## Data Flow

1. **App launch** → Request `EKEventStore` access (macOS shows permission dialog on first launch)
2. **On access granted** → Fetch today's events from all visible calendars
3. **Render** → Split events into all-day and timed, sort timed by start time, display in popover
4. **Menu bar text** → Find next upcoming event, calculate countdown, update every 60 seconds
5. **Refresh** → Re-fetch events from EventKit every 5 minutes
6. **Click event** → Open the event's URL in the default browser via `NSWorkspace`

## Calendar Filtering

The app fetches events from **all calendars** available in EventKit. This includes all calendars the user has toggled on in their Google account (synced via macOS Internet Accounts). No in-app calendar picker is needed.

## Scope Boundaries

**In scope:**
- Menu bar icon with live countdown text
- Popover with today's all-day events (colored pills) and timed events (banded rows)
- Click event to open in browser
- Follow system dark/light mode
- 5-minute refresh from EventKit
- 60-second countdown update
- Empty state for no-events days
- Auto-size popover to content

**Out of scope:**
- Onboarding or welcome screen
- In-app calendar selection/filtering
- Event creation or editing
- Notifications or alerts
- Multi-day view
- Settings UI
- Tomorrow's events preview
- Scroll behavior (popover fits all content)
