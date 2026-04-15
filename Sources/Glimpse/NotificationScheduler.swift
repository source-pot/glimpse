import Foundation
import EventKit
import UserNotifications
import os

struct NotificationMarker: Equatable {
    let identifier: String
    let minutesBefore: Int
    let fireDate: Date
}

enum NotificationSchedulerLogic {
    static let intervalsMinutes: [Int] = [10, 5, 1]
    static let reverifyToleranceSeconds: TimeInterval = 30

    static func markers(for event: CalendarEvent, now: Date = Date()) -> [NotificationMarker] {
        guard !event.isAllDay else { return [] }
        return intervalsMinutes.compactMap { minutes in
            let fireDate = event.startDate.addingTimeInterval(TimeInterval(-minutes * 60))
            guard fireDate > now else { return nil }
            return NotificationMarker(
                identifier: "glimpse.\(event.id).\(minutes)",
                minutesBefore: minutes,
                fireDate: fireDate
            )
        }
    }

    static func body(title: String, minutesBefore: Int) -> String {
        let unit = minutesBefore == 1 ? "minute" : "minutes"
        return "\(title) starts in \(minutesBefore) \(unit)"
    }
}

@MainActor
final class NotificationScheduler {
    private let store: EKEventStore
    private let center: UNUserNotificationCenter
    private var timers: [String: DispatchSourceTimer] = [:]
    private var authorized = false
    private let log = Logger(subsystem: "co.uk.raviga.glimpse", category: "notifications")

    init(store: EKEventStore, center: UNUserNotificationCenter = .current()) {
        self.store = store
        self.center = center
    }

    func requestAuthorization() async {
        do {
            authorized = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            log.error("notification authorization failed: \(error.localizedDescription, privacy: .public)")
            authorized = false
        }
    }

    func rescheduleAll(for events: [CalendarEvent]) {
        cancelAll()
        guard authorized else { return }

        let now = Date()
        for event in events {
            for marker in NotificationSchedulerLogic.markers(for: event, now: now) {
                scheduleTimer(for: event, marker: marker)
            }
        }
    }

    func cancelAll() {
        for timer in timers.values { timer.cancel() }
        timers.removeAll()
    }

    private func scheduleTimer(for event: CalendarEvent, marker: NotificationMarker) {
        let timer = DispatchSource.makeTimerSource(queue: .main)
        let deadline = DispatchTime.now() + max(0, marker.fireDate.timeIntervalSinceNow)
        timer.schedule(deadline: deadline)

        let eventID = event.id
        let expectedStart = event.startDate
        let minutesBefore = marker.minutesBefore
        let identifier = marker.identifier
        let externalID = event.calendarItemExternalID

        timer.setEventHandler { [weak self] in
            self?.fire(
                identifier: identifier,
                eventID: eventID,
                expectedStart: expectedStart,
                minutesBefore: minutesBefore,
                externalID: externalID
            )
        }
        timers[marker.identifier] = timer
        timer.resume()
    }

    private func fire(
        identifier: String,
        eventID: String,
        expectedStart: Date,
        minutesBefore: Int,
        externalID: String?
    ) {
        timers.removeValue(forKey: identifier)

        guard let ekEvent = store.event(withIdentifier: eventID) else {
            log.debug("drop \(identifier, privacy: .public): event no longer exists")
            return
        }
        guard !ekEvent.isAllDay else {
            log.debug("drop \(identifier, privacy: .public): event is now all-day")
            return
        }
        let drift = abs(ekEvent.startDate.timeIntervalSince(expectedStart))
        guard drift <= NotificationSchedulerLogic.reverifyToleranceSeconds else {
            log.debug("drop \(identifier, privacy: .public): start time shifted by \(drift, privacy: .public)s")
            return
        }

        let title = ekEvent.title ?? "Calendar event"
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = NotificationSchedulerLogic.body(title: title, minutesBefore: minutesBefore)
        content.sound = .default
        if let externalID {
            content.userInfo["calendarItemExternalID"] = externalID
        }
        content.userInfo["eventStartDate"] = expectedStart.timeIntervalSince1970

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        center.add(request) { [log] error in
            if let error {
                log.error("notification add failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
