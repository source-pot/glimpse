import Testing
import Foundation
@testable import Glimpse

@Test func testMarkersForTimedEventReturnsTenFiveOne() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-1",
        title: "Standup",
        startDate: now.addingTimeInterval(15 * 60),
        endDate: now.addingTimeInterval(30 * 60),
        isAllDay: false
    )

    let markers = NotificationSchedulerLogic.markers(for: event, now: now)

    #expect(markers.count == 3)
    #expect(markers.map(\.minutesBefore) == [10, 5, 1])
    #expect(markers[0].fireDate == event.startDate.addingTimeInterval(-10 * 60))
    #expect(markers[1].fireDate == event.startDate.addingTimeInterval(-5 * 60))
    #expect(markers[2].fireDate == event.startDate.addingTimeInterval(-1 * 60))
    #expect(markers[0].identifier == "glimpse.evt-1.10")
    #expect(markers[1].identifier == "glimpse.evt-1.5")
    #expect(markers[2].identifier == "glimpse.evt-1.1")
}

@Test func testMarkersSkipsMarkersInThePast() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-2",
        title: "Soon",
        startDate: now.addingTimeInterval(3 * 60),
        endDate: now.addingTimeInterval(30 * 60),
        isAllDay: false
    )

    let markers = NotificationSchedulerLogic.markers(for: event, now: now)

    #expect(markers.map(\.minutesBefore) == [1])
}

@Test func testMarkersEmptyForAllDayEvent() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-3",
        title: "Holiday",
        startDate: now.addingTimeInterval(3600),
        endDate: now.addingTimeInterval(90_000),
        isAllDay: true
    )

    let markers = NotificationSchedulerLogic.markers(for: event, now: now)

    #expect(markers.isEmpty)
}

@Test func testMarkersEmptyWhenEventAlreadyStarted() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-4",
        title: "Started",
        startDate: now.addingTimeInterval(-60),
        endDate: now.addingTimeInterval(1800),
        isAllDay: false
    )

    let markers = NotificationSchedulerLogic.markers(for: event, now: now)

    #expect(markers.isEmpty)
}

@Test func testNotificationBodyPluralization() {
    #expect(NotificationSchedulerLogic.body(title: "Standup", minutesBefore: 10) == "Standup starts in 10 minutes")
    #expect(NotificationSchedulerLogic.body(title: "Standup", minutesBefore: 5) == "Standup starts in 5 minutes")
    #expect(NotificationSchedulerLogic.body(title: "Standup", minutesBefore: 1) == "Standup starts in 1 minute")
}
