import Observation

@MainActor
@Observable
final class WatchlistModel {
    private var listLanguage: AppLanguage?
    private let movies = PagedModel<CatalogItem>()
    private let television = PagedModel<CatalogItem>()
    private var loadedSessionID: String?
    private var membership: [MediaID: Bool] = [:]
    private var updating = Set<MediaID>()
    @ObservationIgnored private var membershipTask: Task<Void, Never>?
    private let repository: any WatchlistRepository
    private let session: SessionModel

    init(repository: any WatchlistRepository, session: SessionModel) {
        self.repository = repository
        self.session = session
    }

    var sessionID: String? { session.account?.id }
    var hasPendingWrites: Bool { loadedSessionID == sessionID && !updating.isEmpty }

    func isUpdating(_ id: MediaID) -> Bool {
        loadedSessionID == sessionID && updating.contains(id)
    }

    func isSaved(_ id: MediaID) -> Bool {
        loadedSessionID == sessionID && membership[id] == true
    }

    func isListActive(language: AppLanguage) -> Bool {
        sessionID != nil && loadedSessionID == sessionID && listLanguage == language
    }

    func list(_ kind: MediaKind) -> PagedModel<CatalogItem> {
        kind == .movie ? movies : television
    }

    func loadList(_ kind: MediaKind, language: AppLanguage, refresh: Bool = false) async {
        guard !Task.isCancelled, let account = currentAccount() else { return }
        let pages = list(kind)
        if listLanguage != language {
            movies.reset()
            television.reset()
            listLanguage = language
        }
        if refresh {
            membershipTask?.cancel()
            membership = membership.filter { $0.key.kind != kind }
            pages.reset()
        }
        await pages.resume { [weak self] number in
            guard let self else { throw CancellationError() }
            let page = try await self.fetchPage(kind, number: number, language: language, account: account)
            for item in page.items where self.membership[item.id] != true {
                self.membership[item.id] = true
            }
            return page
        }
    }

    func refreshMembership(language: AppLanguage, refreshLists: Bool = false) async {
        guard !Task.isCancelled, let account = currentAccount() else { return }
        membershipTask?.cancel()
        if refreshLists {
            membership.removeAll()
            movies.reset()
            television.reset()
        }
        let task = Task {
            for kind in [MediaKind.movie, .tv] {
                // Warm card indicators with a bounded read of the most recent saves.
                // The library loads further pages as the user scrolls.
                for number in 1...8 {
                    do {
                        let page = try await fetchPage(kind, number: number, language: language, account: account)
                        for item in page.items where membership[item.id] == nil {
                            membership[item.id] = true
                        }
                        if page.next == nil { break }
                    } catch {
                        break
                    }
                }
            }
        }
        membershipTask = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    func loadMembership(_ id: MediaID) async throws {
        guard !Task.isCancelled, let account = currentAccount(),
              membership[id] == nil, !isUpdating(id) else { return }
        do {
            let saved = try await repository.contains(id, session: account)
            try checkRead(account)
            if membership[id] == nil, !isUpdating(id) { membership[id] = saved }
        } catch {
            if !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    func save(_ id: MediaID) async throws -> Bool {
        try await setSaved(true, id: id)
    }

    func remove(_ id: MediaID) async throws -> Bool {
        try await setSaved(false, id: id)
    }

    private func setSaved(_ saved: Bool, id: MediaID) async throws -> Bool {
        try Task.checkCancellation()
        guard let account = currentAccount(), !session.busy, updating.insert(id).inserted else { return false }
        defer {
            if loadedSessionID == account.id { updating.remove(id) }
        }

        do {
            try await repository.setWatchlist(saved, id: id, session: account)
            guard sessionID == account.id else { throw CancellationError() }
            membership[id] = saved
            // A write can shift rows across server pages. A visible library
            // reloads its first page and continues through ordinary pagination.
            let pages = list(id.kind)
            if let language = listLanguage, pages.next != 1 || pages.loading || pages.error != nil {
                pages.reset()
                await loadList(id.kind, language: language)
            }
            return sessionID == account.id
        } catch {
            session.handleAccountError(error, sessionID: account.id)
            throw error
        }
    }

    private func currentAccount() -> AccountSession? {
        let account = session.account
        if loadedSessionID != account?.id {
            membershipTask?.cancel()
            membershipTask = nil
            membership.removeAll()
            updating.removeAll()
            movies.reset()
            television.reset()
            loadedSessionID = account?.id
        }
        return account
    }

    private func checkRead(_ account: AccountSession) throws {
        try Task.checkCancellation()
        guard sessionID == account.id else { throw CancellationError() }
    }

    private func fetchPage(
        _ kind: MediaKind, number: Int, language: AppLanguage, account: AccountSession
    ) async throws -> Page<CatalogItem> {
        try checkRead(account)
        do {
            let page = try await repository.watchlist(kind, session: account, page: number, language: language)
            try checkRead(account)
            guard page.number == number else { throw AppError.invalidResponse }
            return page
        } catch {
            if !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }
}
