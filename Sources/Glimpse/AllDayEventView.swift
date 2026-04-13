import SwiftUI

struct AllDayEventView: View {
    let event: CalendarEvent

    var body: some View {
        Text(event.title)
            .font(.system(size: 13))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(pillColor.opacity(0.2))
            .foregroundColor(pillColor)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }

    private var pillColor: Color {
        if let cgColor = event.calendarColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
}
