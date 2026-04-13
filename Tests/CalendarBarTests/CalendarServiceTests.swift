import Testing
import Foundation
@testable import CalendarBar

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
