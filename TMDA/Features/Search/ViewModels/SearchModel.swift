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

    func search(_ scope: Scope, repository: any SearchRepository) async {
        guard !Task.isCancelled else { return }
        if activeScope == scope {
            await results.resume { page in try await self.fetch(scope, page: page, repository: repository) }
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
            try await self.fetch(scope, page: page, repository: repository)
        }
    }

    func fetch(_ scope: Scope, page: Int, repository: any SearchRepository) async throws -> Page<CatalogItem> {
        try await repository.search(scope.query, kind: scope.kind, page: page, language: scope.language)
    }
}
