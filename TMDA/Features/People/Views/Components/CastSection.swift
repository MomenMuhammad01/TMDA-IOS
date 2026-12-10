import SwiftUI

struct CastSection: View {
    @Environment(\.appLanguage) private var language
    @ScaledMetric(relativeTo: .subheadline) private var width: CGFloat = 126
    let cast: [CastMember]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: language.text("Cast"))
                .padding(.horizontal, Theater.gutter)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(cast.uniqued(by: \.id)) { member in
                        PersonCard(id: member.id, name: member.name, photo: member.profilePath, credit: member.character)
                            .frame(width: min(width, 225))
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByFew))
        }
    }
}
