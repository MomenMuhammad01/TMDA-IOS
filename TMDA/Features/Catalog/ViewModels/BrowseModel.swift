import Foundation
import Observation

@MainActor
@Observable
final class BrowseModel {
    private(set) var language: AppLanguage?
    private(set) var states: [Shelf: LoadState<[CatalogItem]>] = [:]
    @ObservationIgnored private var generation = UUID()

    func load(_ shelves: [Shelf], language: AppLanguage, catalog: any CatalogRepository, refresh: Bool = false) async {
        let generation = UUID()
        self.generation = generation
        if self.language != language { states = [:] }
        self.language = language
        for shelf in shelves { states[shelf] = .loading }

        await withTaskGroup(of: (Shelf, Result<[CatalogItem], Error>).self) { group in
            for shelf in shelves {
                group.addTask {
                    do {
                        let page = try await catalog.shelf(shelf, page: 1, language: language, refresh: refresh)
                        return (shelf, .success(page.items))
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
                case .success(let items): states[shelf] = .loaded(items)
                case .failure(let error): states[shelf] = .failed(error.tmdbMessageKey)
                }
            }
        }
    }

    func retry(_ shelf: Shelf, language: AppLanguage, catalog: any CatalogRepository) async {
        guard self.language == language else { return }
        let generation = self.generation
        states[shelf] = .loading
        do {
            let page = try await catalog.shelf(shelf, page: 1, language: language, refresh: true)
            guard generation == self.generation, !Task.isCancelled else { return }
            states[shelf] = .loaded(page.items)
        } catch {
            guard generation == self.generation, !Task.isCancelled else { return }
            states[shelf] = .failed(error.tmdbMessageKey)
        }
    }
}
