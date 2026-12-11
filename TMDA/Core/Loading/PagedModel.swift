import Foundation
import Observation

@MainActor
@Observable
final class PagedModel<Item: Identifiable & Sendable> where Item.ID: Sendable {
    typealias Fetch = @MainActor (Int) async throws -> Page<Item>

    private(set) var items: [Item] = []
    private(set) var next: Int? = 1
    private(set) var loading = false
    private(set) var error: String?
    private(set) var generation = UUID()
    @ObservationIgnored private var request: Task<Page<Item>, Error>?
    @ObservationIgnored private var identities = Set<Item.ID>()

    func reset() {
        request?.cancel()
        request = nil
        generation = UUID()
        items = []
        identities = []
        next = 1
        loading = false
        error = nil
    }

    func start(initial: Page<Item>? = nil, fetch: @escaping Fetch) async {
        guard !Task.isCancelled else { return }
        reset()
        if let initial, initial.number == 1 {
            apply(initial)
        } else {
            await loadNext(fetch: fetch)
        }
    }

    func resume(fetch: @escaping Fetch) async {
        guard next == 1, error == nil else { return }
        await loadNext(fetch: fetch)
    }

    func loadAutomatically(page: Int, generation: UUID, fetch: @escaping Fetch) async {
        guard self.generation == generation, next == page, page > 1, error == nil else { return }
        await loadNext(fetch: fetch)
    }

    func loadNext(fetch: @escaping Fetch) async {
        guard !loading, !Task.isCancelled else { return }
        guard var number = next else { return }
        let generation = self.generation
        loading = true
        error = nil
        defer {
            if generation == self.generation {
                request = nil
                loading = false
            }
        }

        do {
            // A filtered or overlapping page may add no rows. Allow one
            // more page without scroll movement before requiring a retry.
            for _ in 0..<2 {
                let page = try await requestPage(number, fetch: fetch)
                try Task.checkCancellation()
                guard generation == self.generation else { return }
                guard page.number == number else { throw AppError.invalidResponse }
                if page.next == nil || page.items.contains(where: { !identities.contains($0.id) }) {
                    apply(page)
                    return
                }
                number += 1
            }
            throw AppError.invalidResponse
        } catch is CancellationError {
            return
        } catch {
            if generation == self.generation, !Task.isCancelled {
                next = number
                self.error = error.tmdbMessageKey
            }
        }
    }

    func remove(id: Item.ID) {
        if identities.remove(id) != nil { items.removeAll { $0.id == id } }
    }

    private func requestPage(_ number: Int, fetch: @escaping Fetch) async throws -> Page<Item> {
        let task = Task { try await fetch(number) }
        request = task
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }

    private func apply(_ page: Page<Item>) {
        let unique = page.items.filter { identities.insert($0.id).inserted }
        if !unique.isEmpty { items.append(contentsOf: unique) }
        next = page.next
    }
}
