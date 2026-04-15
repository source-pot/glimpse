import Foundation

struct NotificationMarker: Equatable {
    let identifier: String
    let minutesBefore: Int
    let fireDate: Date
}

enum NotificationScheduler {
    static let intervalsMinutes: [Int] = [10, 5, 1]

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
