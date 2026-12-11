import SwiftUI
import UIKit

enum AppRoute: Hashable {
    case item(MediaID)
    case movies(CatalogSource<MovieShelf>, LocalizedPage<CatalogItem>)
    case television(CatalogSource<TVShelf>, LocalizedPage<CatalogItem>)
    case reviews(MediaID, LocalizedPage<Review>)
    case seasons(seriesID: Int, summaries: [SeasonSummary])
    case season(Int, Int)
    case episode(Int, Int, Int)
    case watchlist(MediaKind)
    case about
}

extension View {
    @MainActor
    func appTabRoot(services: AppServices) -> some View {
        navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .overlay(alignment: .bottom) { TabBarLighting() }
        .navigationDestination(for: AppRoute.self) { route in
            Group {
                switch route {
                case .item(let id):
                    switch id.kind {
                    case .movie: MovieDetailsScreen(model: services.movieDetailsModel(id: id.value), id: id)
                    case .tv: TVDetailsScreen(model: services.televisionDetailsModel(id: id.value), id: id)
                    case .person: PersonScreen(model: services.personModel(id: id.value))
                    }
                case .movies(let source, let initial):
                    SeeAllMoviesScreen(model: services.movieLibraryModel(source: source, initial: initial), source: source)
                case .television(let source, let initial):
                    SeeAllTVShowsScreen(model: services.televisionLibraryModel(source: source, initial: initial), source: source)
                case .reviews(let id, let initial):
                    ReviewsScreen(model: services.reviewsModel(id: id, initial: initial))
                case .seasons(let seriesID, let summaries):
                    SeasonsScreen(seriesID: seriesID, seasons: summaries)
                case .season(let series, let number):
                    SeasonScreen(model: services.seasonModel(series: series, number: number), seriesID: series, number: number)
                case .episode(let series, let season, let episode):
                    EpisodeScreen(model: services.episodeModel(series: series, season: season, number: episode), number: episode)
                case .watchlist(let kind):
                    WatchlistScreen(kind: kind)
                case .about:
                    AboutScreen()
                }
            }
            .background { NativeBackGesture().allowsHitTesting(false) }
        }
    }
}

// Keep UIKit's leading-edge recognizer and interactive transition. Scope its delegate
// to the visible destination so content pans elsewhere use the default handling.
private struct NativeBackGesture: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        private weak var edge: UIGestureRecognizer?
        private weak var originalDelegate: (any UIGestureRecognizerDelegate)?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let edge = navigationController?.interactivePopGestureRecognizer, edge.delegate !== self else { return }
            self.edge = edge
            if let previous = edge.delegate as? Controller {
                originalDelegate = previous.originalDelegate
            } else {
                originalDelegate = edge.delegate
            }
            edge.delegate = self
        }

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if edge?.delegate === self { edge?.delegate = originalDelegate }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let navigationController, navigationController.viewControllers.count > 1,
                  navigationController.transitionCoordinator == nil else { return false }
            return originalDelegate?.gestureRecognizerShouldBegin?(gestureRecognizer) ?? true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            originalDelegate?.gestureRecognizer?(gestureRecognizer, shouldReceive: touch) ?? true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            // Let the native leading-edge gesture resolve before a competing scroll pan.
            other.view is UIScrollView || other === navigationController?.interactiveContentPopGestureRecognizer
        }
    }
}
