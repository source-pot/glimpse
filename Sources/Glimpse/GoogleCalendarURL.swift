import Foundation

enum GoogleCalendarURL {
    static func dayView(for date: Date, calendar: Calendar = .current) -> URL? {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year,
              let month = components.month,
              let day = components.day else { return nil }
        let path = String(format: "%04d/%02d/%02d", year, month, day)
        return URL(string: "https://calendar.google.com/calendar/r/day/\(path)")
    }
}
