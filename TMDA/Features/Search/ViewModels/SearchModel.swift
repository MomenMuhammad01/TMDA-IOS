import Foundation
import Observation

@MainActor
@Observable
final class SearchModel {
    struct Scope: Equatable {
        let query: String
        let kind: MediaKind
        let language: AppLanguage
    }

    let results = PagedModel<CatalogItem>()
    private(set) var activeScope: Scope?

    func search(_ scope: Scope, catalog: any CatalogRepository) async {
        results.reset()
        activeScope = nil
        guard !scope.query.isEmpty else { return }

        do {
            try await Task.sleep(for: .milliseconds(300))
            try Task.checkCancellation()
        } catch {
            return
        }

        activeScope = scope
        await results.start { page in
            try await fetch(scope, page: page, catalog: catalog)
        }
    }

    func loadNext(_ scope: Scope, catalog: any CatalogRepository) async {
        guard activeScope == scope else { return }
        await results.loadNext { page in
            try await fetch(scope, page: page, catalog: catalog)
        }
    }

    private func fetch(_ scope: Scope, page: Int, catalog: any CatalogRepository) async throws -> Page<CatalogItem> {
        try await catalog.search(scope.query, kind: scope.kind, page: page, language: scope.language)
    }
}
