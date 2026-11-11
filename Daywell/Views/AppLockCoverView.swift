import DaywellCore
import SwiftUI

struct PrivacyCoverView: View {
    var body: some View {
        ZStack {
            Color.dwCanvas.ignoresSafeArea()
            VStack(spacing: DWSpacing.md) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 54, weight: .light))
                    .foregroundStyle(Color.dwSageDeep)
                Text("Daywell")
                    .font(.dwTitle)
                    .foregroundStyle(Color.dwInk)
            }
            .accessibilityHidden(true)
        }
    }
}

struct AppLockCoverView: View {
    let onUnlockRequested: () -> Void
    var errorMessage: String? = nil

    var body: some View {
        ZStack {
            Color.dwCanvas.ignoresSafeArea()

            VStack(spacing: DWSpacing.lg) {
                Spacer()

                Image(systemName: "lock.fill")
                    .font(.system(size: 48, weight: .regular))
                    .foregroundStyle(Color.dwSageDeep)
                    .accessibilityHidden(true)

                VStack(spacing: DWSpacing.xs) {
                    Text("Daywell is locked")
                        .font(.dwTitle)
                        .foregroundStyle(Color.dwInk)

                    Text("Use Face ID, Touch ID, or your passcode to continue.")
                        .font(.dwBody)
                        .foregroundStyle(Color.dwInkSoft)
                        .multilineTextAlignment(.center)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwClay)
                        .multilineTextAlignment(.center)
                        .accessibilityLabel("Unlock error: \(errorMessage)")
                }

                Spacer()

                DWButton("Unlock Daywell", style: .primary) {
                    onUnlockRequested()
                }
                .accessibilityLabel("Unlock Daywell button")
                .padding(.horizontal, DWSpacing.screenMargin)
                .padding(.bottom, DWSpacing.xl)
            }
        }
    }
}
