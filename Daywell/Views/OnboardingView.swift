import DaywellCore
import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    var onComplete: (() -> Void)?
    var isReviewMode: Bool = false

    @State private var currentPage = 0

    var body: some View {
        ZStack {
            Color.dwCanvas.ignoresSafeArea()

            VStack(spacing: DWSpacing.lg) {
                HStack {
                    Spacer()
                    Button(isReviewMode ? "Done" : "Skip") {
                        completeOnboarding()
                    }
                    .font(.dwBody)
                    .foregroundStyle(Color.dwInkSoft)
                    .accessibilityLabel(isReviewMode ? "Done reviewing onboarding" : "Skip onboarding")
                }
                .padding(.horizontal, DWSpacing.screenMargin)
                .padding(.top, DWSpacing.sm)

                TabView(selection: $currentPage) {
                    onboardingPage(
                        index: 0,
                        systemImage: "leaf.fill",
                        iconColor: Color.dwSageDeep,
                        title: "Welcome to Daywell",
                        subtitle: "A calm, gentle day companion.",
                        bodyText: "Daywell adapts to your capacity each day. Plan without pressure, move tasks forward gently, and take things one day at a time."
                    )
                    .tag(0)

                    onboardingPage(
                        index: 1,
                        systemImage: "heart.text.square",
                        iconColor: Color.dwSageDeep,
                        title: "Not a medical app",
                        subtitle: "Careful support, not clinical advice.",
                        bodyText: "Daywell is designed for low-energy and neurodivergent days. It does not provide medical diagnoses, treatment instructions, or clinical health monitoring."
                    )
                    .tag(1)

                    onboardingPage(
                        index: 2,
                        systemImage: "lock.shield.fill",
                        iconColor: Color.dwSageDeep,
                        title: "Private to your iPhone",
                        subtitle: "Your data never leaves this device.",
                        bodyText: "Daywell has no tracking, no analytics, no accounts, and no network access. Because your data is not stored in the cloud, you can export an encrypted backup anytime in Settings."
                    )
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                VStack(spacing: DWSpacing.sm) {
                    DWButton(
                        currentPage == 2 ? "Get started" : "Next",
                        style: .primary,
                        action: {
                            if currentPage < 2 {
                                withAnimation {
                                    currentPage += 1
                                }
                            } else {
                                completeOnboarding()
                            }
                        }
                    )
                    .accessibilityLabel(currentPage == 2 ? "Get started button" : "Next page button")
                }
                .padding(.horizontal, DWSpacing.screenMargin)
                .padding(.bottom, DWSpacing.lg)
            }
        }
    }

    private func onboardingPage(
        index: Int,
        systemImage: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        bodyText: String
    ) -> some View {
        VStack(spacing: DWSpacing.lg) {
            Spacer()

            Image(systemName: systemImage)
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(iconColor)
                .padding(.bottom, DWSpacing.md)
                .accessibilityHidden(true)

            VStack(spacing: DWSpacing.xs) {
                Text(title)
                    .font(.dwDisplay)
                    .foregroundStyle(Color.dwInk)
                    .multilineTextAlignment(.center)

                Text(subtitle)
                    .font(.dwHeadline)
                    .foregroundStyle(Color.dwSageDeep)
                    .multilineTextAlignment(.center)
            }

            Text(bodyText)
                .font(.dwBody)
                .foregroundStyle(Color.dwInkSoft)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DWSpacing.md)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, DWSpacing.screenMargin)
    }

    private func completeOnboarding() {
        onComplete?()
        dismiss()
    }
}
