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

        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "Calendar")
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageLeading
        }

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

    nonisolated static func countdownText(for title: String, timeUntil seconds: TimeInterval) -> String {
        if seconds <= 0 {
            return "\(title) (now)"
        }

        if seconds < 60 {
            return "\(title) in <1m"
        }

        let totalMinutes = Int(round(seconds / 60))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours == 0 {
            return "\(title) in \(minutes)m"
        } else if minutes == 0 {
            return "\(title) in \(hours)h"
        } else {
            return "\(title) in \(hours)h \(minutes)m"
        }
    }

    nonisolated static func noMoreEventsText() -> String {
        "No more events"
    }

    nonisolated static func noEventsTodayText() -> String {
        "No events today"
    }
}
