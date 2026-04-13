import SwiftUI

struct TimedEventRow: View {
    let event: CalendarEvent
    let isAlternate: Bool
    @Environment(\.colorScheme) private var colorScheme

    private var timeColor: Color {
        colorScheme == .dark
            ? Color(red: 0.4, green: 0.75, blue: 0.9)   // light teal for dark mode
            : Color(red: 0.0, green: 0.4, blue: 0.55)    // dark teal for light mode
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var body: some View {
        HStack(spacing: 8) {
            Text(Self.timeFormatter.string(from: event.startDate))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(timeColor)
                .monospacedDigit()

            Text("→")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.5))

            Text(Self.timeFormatter.string(from: event.endDate))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(timeColor)
                .monospacedDigit()

            Text(event.title)
                .font(.system(size: 14))
                .foregroundColor(.primary)
                .padding(.leading, 4)

            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(isAlternate ? Color.primary.opacity(0.04) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
    }
}
