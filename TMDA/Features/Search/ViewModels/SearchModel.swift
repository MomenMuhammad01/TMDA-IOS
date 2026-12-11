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

    private let repository: any SearchRepository

    init(repository: any SearchRepository) {
        self.repository = repository
    }

    func search(_ scope: Scope) async {
        guard !Task.isCancelled else { return }
        let repository = self.repository
        let fetch: PagedModel<CatalogItem>.Fetch = { page in
            try await repository.search(scope.query, kind: scope.kind, page: page, language: scope.language)
        }
        if activeScope == scope {
            await results.resume(fetch: fetch)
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
        await results.start(fetch: fetch)
    }
}
