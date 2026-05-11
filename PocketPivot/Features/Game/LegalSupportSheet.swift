import SwiftUI

struct LegalSupportSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    card(
                        title: "Privacy Snapshot",
                        accent: AppTheme.success,
                        lines: [
                            "Pocket Pivot stores progress, daily challenge state, and local high scores on-device with UserDefaults.",
                            "Rewarded ads are used for reroll and revive. Firebase analytics is intentionally disabled in the current build.",
                            "No account creation, social graph, or user-uploaded content is required to play."
                        ]
                    )

                    card(
                        title: "Support Readiness",
                        accent: AppTheme.warning,
                        lines: [
                            "This build includes in-app legal and support details so reviewers can see how the app handles privacy and ads.",
                            "Before App Store submission, publish the matching privacy policy and support page URLs in App Store Connect.",
                            "Keep those public pages aligned with the copy in APP_STORE_METADATA.md and your review notes."
                        ]
                    )

                    card(
                        title: "Ad Disclosure",
                        accent: AppTheme.accent,
                        lines: [
                            "Rewarded ads are optional and only unlock reroll or revive after the ad fully closes.",
                            "No digital content is sold outside the App Store. There is no IAP paywall in the current version.",
                            "If you later add personalized ads or tracking, add ATT before shipping that update."
                        ]
                    )
                }
                .padding(20)
            }
            .background(
                LinearGradient(
                    colors: [AppTheme.backgroundTop, AppTheme.backgroundMid, AppTheme.backgroundBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Legal & Support")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
    }

    private func card(title: String, accent: Color, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline.weight(.heavy))
                .foregroundStyle(.white)

            ForEach(lines, id: \.self) { line in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(accent)
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)

                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.84))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.candyPanelFill(accent: accent))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(AppTheme.candyStroke(accent: accent), lineWidth: 1.1)
                )
        )
    }
}
