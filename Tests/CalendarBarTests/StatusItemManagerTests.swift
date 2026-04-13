import Testing
import Foundation
@testable import CalendarBar

@Test func testCountdownMinutesOnly() {
    let text = StatusItemManager.countdownText(
        for: "Stand up",
        timeUntil: 23 * 60 // 23 minutes
    )
    #expect(text == "🗓 Stand up in 23m")
}

@Test func testCountdownHoursAndMinutes() {
    let text = StatusItemManager.countdownText(
        for: "3 Amigos",
        timeUntil: 75 * 60 // 1h 15m
    )
    #expect(text == "🗓 3 Amigos in 1h 15m")
}

@Test func testCountdownExactHour() {
    let text = StatusItemManager.countdownText(
        for: "Planning",
        timeUntil: 120 * 60 // 2h 0m
    )
    #expect(text == "🗓 Planning in 2h")
}

@Test func testCountdownLessThanOneMinute() {
    let text = StatusItemManager.countdownText(
        for: "Stand up",
        timeUntil: 30 // 30 seconds
    )
    #expect(text == "🗓 Stand up in <1m")
}

@Test func testCurrentlyHappening() {
    let text = StatusItemManager.countdownText(
        for: "Stand up",
        timeUntil: 0
    )
    #expect(text == "🗓 Stand up (now)")
}

@Test func testNoMoreEvents() {
    let text = StatusItemManager.noMoreEventsText()
    #expect(text == "🗓 No more events")
}

@Test func testNoEventsToday() {
    let text = StatusItemManager.noEventsTodayText()
    #expect(text == "🗓 No events today")
}
