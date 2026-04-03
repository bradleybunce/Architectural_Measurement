import SwiftUI

struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: page.iconName)
                .font(.system(size: 80))
                .foregroundColor(.accentColor)
                .padding(.bottom, 16)

            Text(page.title)
                .font(.title.bold())
                .multilineTextAlignment(.center)

            Text(page.description)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if !page.bulletPoints.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(page.bulletPoints, id: \.self) { point in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.accentColor)
                                .font(.body)
                            Text(point)
                                .font(.subheadline)
                        }
                    }
                }
                .padding(.horizontal, 40)
            }

            Spacer()
            Spacer()
        }
        .padding()
    }
}

#if DEBUG
struct OnboardingPageView_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingPageView(page: OnboardingContent.pages[0])
    }
}
#endif
