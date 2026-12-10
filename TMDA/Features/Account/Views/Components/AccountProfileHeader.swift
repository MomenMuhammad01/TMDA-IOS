import SwiftUI

struct AccountProfileHeader: View {
    let profile: AccountProfile

    var body: some View {
        HStack(spacing: 15) {
            Artwork(path: profile.image, kind: .profile)
                .frame(width: 62, height: 62)
                .clipShape(Circle())
                .overlay { Circle().strokeBorder(Theater.prism, lineWidth: 2) }
                .shadow(color: Theater.brightCyan.opacity(0.36), radius: 12)
                .shadow(color: Theater.hotPink.opacity(0.26), radius: 10, x: 5)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: profile.displayName)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .accessibilityIdentifier("account-name")
                if profile.displayName != profile.username {
                    Text(verbatim: "\u{2068}@\(profile.username)\u{2069}")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}
