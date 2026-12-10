import SwiftUI

struct TVDetailsScreen: View {
    @Environment(AppServices.self) private var services
    @State private var model = DetailModel<TVDetails>()
    private let id: MediaID

    init(id: Int) {
        self.id = MediaID(kind: .tv, value: id)
    }

    var body: some View {
        LoadPanel(model: model) { language in
            try await services.television.details(id.value, language: language)
        } content: { details in
            GeometryReader { viewport in
                let insets = viewport.safeAreaInsets
                let viewportHeight = viewport.size.height + insets.top + insets.bottom
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        let coverHeight = viewportHeight * 0.48
                        let edgeDepth = TVShowCoverShape.edgeDepth(forHeight: coverHeight)
                        TitleCover(
                            item: details.item, trailer: details.trailer, height: coverHeight, insets: insets,
                            shape: TVShowCoverShape(), edgeDepth: edgeDepth, playLift: edgeDepth
                        )
                        detailContent(details)
                            .frame(maxWidth: Theater.maxWidth)
                            .padding(.leading, insets.leading)
                            .padding(.trailing, insets.trailing)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
                .ignoresSafeArea(.container, edges: [.top, .horizontal])
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            HStack {
                FloatingBackButton(identifier: "title-back")
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theater.gutter)
            .padding(.top, 8)
            .frame(maxWidth: Theater.maxWidth)
        }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .theaterScreen()
    }

    private func detailContent(_ details: TVDetails) -> some View {
        VStack(alignment: .leading, spacing: 26) {
            TitleHeader(item: details.item, tagline: details.tagline, genres: details.genres, runtime: details.runtime)
                .padding(.horizontal, Theater.gutter)
            TitleOverview(overview: details.item.overview)
                .padding(.horizontal, Theater.gutter)
            if !details.seasons.isEmpty {
                SeasonsSection(seriesID: id.value, seasons: details.seasons)
            }
            if !details.cast.isEmpty { CastSection(cast: details.cast) }
            if let reviews = details.reviews, !reviews.items.isEmpty { ReviewPreview(id: id, page: reviews) }
            if let recommendations = details.recommendations, !recommendations.items.isEmpty {
                RelatedTitlesSection(kind: .recommendations, page: recommendations) {
                    .television(.related(id.value, .recommendations), $0)
                }
            }
            if let similar = details.similar, !similar.items.isEmpty {
                RelatedTitlesSection(kind: .similar, page: similar) {
                    .television(.related(id.value, .similar), $0)
                }
            }
        }
    }
}
