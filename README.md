# Glimpse

A lightweight macOS menu bar app that shows today's calendar events at a glance.

Glimpse reads from your Mac's built-in calendar store (EventKit), so it works with any calendar provider you've added in System Settings — Google, iCloud, Exchange, etc. No API keys or OAuth setup required.

## Features

- **Live countdown** in the menu bar showing time until your next event
- **Click to preview** today's schedule in a dropdown panel
- **All-day events** displayed as colored pills at the top
- **Timed events** in a clean list with start/end times
- **Click any event** to open it in Google Calendar
- **Auto-refreshes** every 5 minutes
- **Light and dark mode** support
- **Tiny footprint** — native Swift, ~250KB binary

## Requirements

- macOS 13 (Ventura) or later
- Swift 6.0+ (included with Xcode Command Line Tools)
- A calendar account configured in System Settings > Internet Accounts

## Build and Run

```bash
# Build the .app bundle
scripts/build-app.sh

# Launch it
open Glimpse.app
```

On first launch, macOS will ask for calendar access — grant it and you're good to go.

## Development

```bash
# Build (debug)
swift build

# Run tests
swift test
```

## How It Works

Glimpse runs as a menu bar agent app (no dock icon). It uses:

- **EventKit** to read calendar data synced by macOS
- **NSStatusItem** for the menu bar presence
- **NSPanel** for the dropdown calendar view
- **SwiftUI** for the event list UI

Right-click the menu bar icon to quit.
