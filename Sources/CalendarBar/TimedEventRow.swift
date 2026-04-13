import SwiftUI

struct TimedEventRow: View {
    let event: CalendarEvent
    let isAlternate: Bool

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var body: some View {
        HStack(spacing: 8) {
            Text(Self.timeFormatter.string(from: event.startDate))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.accentColor)
                .monospacedDigit()

            Text("→")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.5))

            Text(Self.timeFormatter.string(from: event.endDate))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.accentColor)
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
