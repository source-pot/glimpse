import SwiftUI
import AppKit

struct EventListView: View {
    @ObservedObject var calendarService: CalendarService

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, d MMMM"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Date header
            Text(Self.dateFormatter.string(from: Date()).uppercased())
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .tracking(0.5)
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 12)

            if calendarService.allDayEvents.isEmpty && calendarService.timedEvents.isEmpty {
                EmptyStateView()
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
            } else {
                // All-day events
                if !calendarService.allDayEvents.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(calendarService.allDayEvents) { event in
                            AllDayEventView(event: event)
                                .onTapGesture { openEvent(event) }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)

                    Divider()
                        .padding(.horizontal, 18)
                        .padding(.bottom, 6)
                }

                // Timed events
                VStack(spacing: 2) {
                    ForEach(Array(calendarService.timedEvents.enumerated()), id: \.element.id) { index, event in
                        TimedEventRow(event: event, isAlternate: index % 2 == 0)
                            .onTapGesture { openEvent(event) }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 16)
            }
        }
        .frame(width: 360)
    }

    private func openEvent(_ event: CalendarEvent) {
        if let externalID = event.calendarItemExternalID,
           let url = URL(string: "https://calendar.google.com/calendar/event?eid=\(externalID)") {
            NSWorkspace.shared.open(url)
        } else {
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy/MM/dd"
            let dateStr = dateFormatter.string(from: event.startDate)
            if let url = URL(string: "https://calendar.google.com/calendar/r/day/\(dateStr)") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}
