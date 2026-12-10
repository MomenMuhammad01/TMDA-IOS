import Foundation
import Observation

@MainActor
@Observable
final class PagedModel<Item: Identifiable & Sendable> where Item.ID: Sendable {
    typealias Fetch = (Int) async throws -> Page<Item>

    private(set) var items: [Item] = []
    private(set) var next: Int? = 1
    private(set) var loading = false
    private(set) var error: String?
    @ObservationIgnored private var generation = UUID()

    func reset() {
        generation = UUID()
        items = []
        next = 1
        loading = false
        error = nil
    }

    func start(initial: Page<Item>? = nil, fetch: Fetch) async {
        reset()
        if let initial {
            apply(initial)
        } else {
            await loadNext(fetch: fetch)
        }
    }

    func loadNext(fetch: Fetch) async {
        guard !loading, let requested = next else { return }
        let generation = self.generation
        loading = true
        error = nil
        defer {
            if generation == self.generation { loading = false }
        }

        do {
            let page = try await fetch(requested)
            try Task.checkCancellation()
            guard generation == self.generation else { return }
            guard page.number == requested else { throw AppError.invalidResponse }
            apply(page)
        } catch is CancellationError {
            return
        } catch {
            if generation == self.generation, !Task.isCancelled { self.error = error.tmdbMessageKey }
        }
    }

    private func apply(_ page: Page<Item>) {
        items = (items + page.items).uniqued(by: \.id)
        next = page.next
    }
}
