import SwiftUI

/// Container that switches between compact (iPhone) and regular (iPad) layouts
/// based on the horizontal size class.
struct AdaptiveLayout<Compact: View, Regular: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let compact: () -> Compact
    let regular: () -> Regular

    init(
        @ViewBuilder compact: @escaping () -> Compact,
        @ViewBuilder regular: @escaping () -> Regular
    ) {
        self.compact = compact
        self.regular = regular
    }

    var body: some View {
        if sizeClass == .compact {
            compact()
        } else {
            regular()
        }
    }
}

#Preview {
    AdaptiveLayout {
        Text("iPhone layout")
    } regular: {
        Text("iPad layout")
    }
}
