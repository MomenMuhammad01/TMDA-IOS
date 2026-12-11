import Foundation
import Observation

@MainActor
@Observable
final class BrowseModel<Shelf: Hashable & Sendable> {
    typealias Fetch = @Sendable (Shelf, AppLanguage, Bool) async throws -> Page<CatalogItem>
    private(set) var language: AppLanguage?
    private(set) var states: [Shelf: LoadState<Page<CatalogItem>>] = [:]
    @ObservationIgnored private var generation = UUID()

    private let shelves: [Shelf]
    private let fetch: Fetch

    init(shelves: [Shelf], fetch: @escaping Fetch) {
        self.shelves = shelves
        self.fetch = fetch
    }

    func load(_ language: AppLanguage, refresh: Bool = false) async {
        guard !Task.isCancelled else { return }
        if self.language != language { states = [:] }
        self.language = language
        let pending = shelves.filter { shelf in
            if refresh || states[shelf] == nil { return true }
            if case .loading = states[shelf] { return true }
            return false
        }
        guard !pending.isEmpty else { return }
        let generation = UUID()
        self.generation = generation
        for shelf in pending { states[shelf] = .loading }

        let fetch = self.fetch
        await withTaskGroup(of: (Shelf, Result<Page<CatalogItem>, Error>).self) { group in
            for shelf in pending {
                group.addTask {
                    do {
                        let page = try await fetch(shelf, language, refresh)
                        return (shelf, .success(page))
                    } catch {
                        return (shelf, .failure(error))
                    }
                }
            }

            for await (shelf, result) in group {
                guard generation == self.generation, !Task.isCancelled else {
                    group.cancelAll()
                    return
                }
                switch result {
                case .success(let page): states[shelf] = .loaded(page)
                case .failure(let error) where !(error is CancellationError):
                    states[shelf] = .failed(error.tmdbMessageKey)
                case .failure: break
                }
            }
        }
    }

    func retry(_ shelf: Shelf, language: AppLanguage) async {
        guard self.language == language else { return }
        let generation = self.generation
        states[shelf] = .loading
        do {
            let page = try await fetch(shelf, language, true)
            guard generation == self.generation, !Task.isCancelled else { return }
            states[shelf] = .loaded(page)
        } catch is CancellationError {
            return
        } catch {
            guard generation == self.generation, !Task.isCancelled else { return }
            states[shelf] = .failed(error.tmdbMessageKey)
        }
    }
}
