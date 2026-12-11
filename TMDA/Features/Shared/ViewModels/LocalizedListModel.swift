import Observation

@MainActor
@Observable
final class LocalizedListModel<Item: Identifiable & Hashable & Sendable> where Item.ID: Sendable {
    typealias Fetch = @MainActor (AppLanguage, Int, Bool) async throws -> Page<Item>

    let pages = PagedModel<Item>()
    private(set) var language: AppLanguage?
    private let initial: LocalizedPage<Item>
    private let fetch: Fetch

    init(initial: LocalizedPage<Item>, fetch: @escaping Fetch) {
        self.initial = initial
        self.fetch = fetch
    }

    func seed(for language: AppLanguage) -> Page<Item>? {
        initial.language == language ? initial.page : nil
    }

    func load(_ language: AppLanguage, refresh: Bool = false) async {
        guard !Task.isCancelled else { return }
        let fetch = self.fetch
        if !refresh && self.language == language {
            await pages.resume { try await fetch(language, $0, false) }
        } else {
            self.language = language
            await pages.start(initial: refresh ? nil : seed(for: language)) { page in
                try await fetch(language, page, refresh && page == 1)
            }
        }
    }
}
