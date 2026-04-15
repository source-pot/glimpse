import Testing
import Foundation
@testable import Glimpse

@Test func testDayViewURLFormatsDateAsYearMonthDay() {
    var components = DateComponents()
    components.year = 2026
    components.month = 4
    components.day = 15
    components.hour = 9
    components.minute = 30
    let date = Calendar(identifier: .gregorian).date(from: components)!

    let url = GoogleCalendarURL.dayView(for: date, calendar: Calendar(identifier: .gregorian))

    #expect(url?.absoluteString == "https://calendar.google.com/calendar/r/day/2026/04/15")
}

@Test func testDayViewURLPadsSingleDigitMonthAndDay() {
    var components = DateComponents()
    components.year = 2026
    components.month = 1
    components.day = 5
    let date = Calendar(identifier: .gregorian).date(from: components)!

    let url = GoogleCalendarURL.dayView(for: date, calendar: Calendar(identifier: .gregorian))

    #expect(url?.absoluteString == "https://calendar.google.com/calendar/r/day/2026/01/05")
}
