import SwiftUI

struct OnboardingContainerView: View {
    @Binding var hasSeenOnboarding: Bool
    @State private var currentPage = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TabView(selection: $currentPage) {
                ForEach(0..<OnboardingContent.pages.count, id: \.self) { index in
                    OnboardingPageView(page: OnboardingContent.pages[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            if currentPage < OnboardingContent.pages.count - 1 {
                Button("Skip") {
                    hasSeenOnboarding = true
                }
                .font(.body)
                .padding()
            }
        }
        .overlay(alignment: .bottom) {
            if currentPage == OnboardingContent.pages.count - 1 {
                Button(action: {
                    hasSeenOnboarding = true
                }) {
                    Text("Get Started")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
            }
        }
    }
}

#if DEBUG
struct OnboardingContainerView_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingContainerView(hasSeenOnboarding: .constant(false))
    }
}
#endif
