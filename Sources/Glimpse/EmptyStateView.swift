import SwiftUI

struct EmptyStateView: View {
    var body: some View {
        Text("No events today")
            .font(.system(size: 14))
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, minHeight: 80)
    }
}
