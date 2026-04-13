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
            let granted: Bool
            if #available(macOS 14.0, *) {
                granted = try await store.requestFullAccessToEvents()
            } else {
                granted = try await store.requestAccess(to: .event)
            }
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
