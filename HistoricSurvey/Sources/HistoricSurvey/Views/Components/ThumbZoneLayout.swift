import SwiftUI

/// A layout helper that positions content in the lower 2/3 of the screen
/// for iPhone thumb reachability. Passes through on iPad (regular size class).
struct ThumbZoneLayout<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        if sizeClass == .compact {
            VStack(spacing: 0) {
                Spacer(minLength: UIScreen.main.bounds.height / 3)
                content()
            }
        } else {
            content()
        }
    }
}

#Preview("Compact") {
    ThumbZoneLayout {
        Text("Content in thumb zone")
            .frame(maxWidth: .infinity)
            .background(Color.blue.opacity(0.1))
    }
}
