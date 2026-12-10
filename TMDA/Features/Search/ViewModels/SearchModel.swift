import Foundation
import Observation

@MainActor
@Observable
final class SearchModel {
    struct Scope: Hashable {
        let query: String
        let kind: MediaKind
        let language: AppLanguage
    }

    let results = PagedModel<CatalogItem>()
    private(set) var activeScope: Scope?

    func search(_ scope: Scope, catalog: any CatalogRepository) async {
        guard !Task.isCancelled else { return }
        if activeScope == scope {
            await results.resume { page in try await self.fetch(scope, page: page, catalog: catalog) }
            return
        }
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
            try await self.fetch(scope, page: page, catalog: catalog)
        }
    }

    func fetch(_ scope: Scope, page: Int, catalog: any CatalogRepository) async throws -> Page<CatalogItem> {
        try await catalog.search(scope.query, kind: scope.kind, page: page, language: scope.language)
    }
}
