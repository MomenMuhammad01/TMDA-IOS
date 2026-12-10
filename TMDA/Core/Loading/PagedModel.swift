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
    @ObservationIgnored private var loadedThrough = 0
    @ObservationIgnored private var reloadRequired = false
    @ObservationIgnored private var identities = Set<Item.ID>()

    func reset() {
        request?.cancel()
        request = nil
        generation = UUID()
        items = []
        identities = []
        loadedThrough = 0
        reloadRequired = false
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
        if reloadRequired {
            await reloadLoaded(fetch: fetch)
            return
        }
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

    func remove(_ ids: Set<Item.ID>) {
        guard !ids.isEmpty else { return }
        items.removeAll { ids.contains($0.id) }
        identities.subtract(ids)
    }

    /// Revalidate loaded pages after a change can shift server page boundaries.
    /// Keep the existing rows mounted until the replacement prefix is ready.
    func reloadLoaded(fetch: @escaping Fetch) async {
        guard !Task.isCancelled else { return }
        request?.cancel()
        let generation = UUID()
        self.generation = generation
        let limit = max(1, loadedThrough)
        reloadRequired = true
        loading = true
        error = nil
        defer {
            if generation == self.generation {
                request = nil
                loading = false
            }
        }

        do {
            var rows: [Item] = []
            var ids = Set<Item.ID>()
            for number in 1...limit {
                let page = try await requestPage(number, fetch: fetch)
                try Task.checkCancellation()
                guard generation == self.generation else { return }
                guard page.number == number else { throw AppError.invalidResponse }
                rows.append(contentsOf: page.items.filter { ids.insert($0.id).inserted })
                if page.next == nil || number == limit {
                    items = rows
                    identities = ids
                    next = page.next
                    loadedThrough = number
                    reloadRequired = false
                    return
                }
            }
        } catch is CancellationError {
            return
        } catch {
            if generation == self.generation, !Task.isCancelled { self.error = error.tmdbMessageKey }
        }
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
        loadedThrough = page.number
    }
}
