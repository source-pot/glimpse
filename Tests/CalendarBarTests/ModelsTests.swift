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
