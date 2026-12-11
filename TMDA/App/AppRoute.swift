import SwiftUI
import UIKit

enum AppRoute: Hashable {
    case item(MediaID)
    case movies(SeeAllMoviesScreen.Source, LocalizedPage<CatalogItem>)
    case television(SeeAllTVShowsScreen.Source, LocalizedPage<CatalogItem>)
    case reviews(MediaID, LocalizedPage<Review>)
    case seasons(seriesID: Int, summaries: [SeasonSummary])
    case season(Int, Int)
    case episode(Int, Int, Int)
    case watchlist(MediaKind)
    case about
}

extension View {
    func appTabRoot() -> some View {
        navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .overlay(alignment: .bottom) { TabBarLighting() }
        .navigationDestination(for: AppRoute.self) { route in
            Group {
                switch route {
                case .item(let id):
                    switch id.kind {
                    case .movie: MovieDetailsScreen(id: id.value)
                    case .tv: TVDetailsScreen(id: id.value)
                    case .person: PersonScreen(id: id.value)
                    }
                case .movies(let source, let initial):
                    SeeAllMoviesScreen(source: source, initial: initial)
                case .television(let source, let initial):
                    SeeAllTVShowsScreen(source: source, initial: initial)
                case .reviews(let id, let initial):
                    ReviewsScreen(id: id, initial: initial)
                case .seasons(let seriesID, let summaries):
                    SeasonsScreen(seriesID: seriesID, seasons: summaries)
                case .season(let series, let number):
                    SeasonScreen(seriesID: series, number: number)
                case .episode(let series, let season, let episode):
                    EpisodeScreen(seriesID: series, season: season, number: episode)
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
