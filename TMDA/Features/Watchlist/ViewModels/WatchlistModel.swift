import Foundation
import Observation

@MainActor
@Observable
final class WatchlistModel {
    private(set) var scope = UUID()
    private(set) var listLanguage: AppLanguage?
    private let movies = PagedModel<CatalogItem>()
    private let television = PagedModel<CatalogItem>()
    private var savedIDs = Set<MediaID>()
    private var unsavedIDs = Set<MediaID>()
    private var completeKinds = Set<MediaKind>()
    private var pendingWrites: [MediaID: Task<Void, Error>] = [:]
    private var syncTask: Task<Void, Never>?
    @ObservationIgnored private var syncID = UUID()
    @ObservationIgnored private var membershipVersions: [MediaKind: UUID] = [:]
    @ObservationIgnored private var checking = Set<MediaID>()
    @ObservationIgnored private var firstPages: [MediaKind: LocalizedPage<CatalogItem>] = [:]
    private let repository: any WatchlistRepository

    init(repository: any WatchlistRepository) {
        self.repository = repository
    }

    var hasPendingWrites: Bool { !pendingWrites.isEmpty }

    func isUpdating(_ id: MediaID) -> Bool { pendingWrites[id] != nil }

    func membership(_ id: MediaID) -> Bool? {
        if savedIDs.contains(id) { return true }
        return unsavedIDs.contains(id) || completeKinds.contains(id.kind) ? false : nil
    }

    func list(_ kind: MediaKind) -> PagedModel<CatalogItem> {
        kind == .movie ? movies : television
    }

    func loadList(_ kind: MediaKind, language: AppLanguage, session: SessionModel, refresh: Bool = false) async {
        guard !Task.isCancelled else { return }
        if listLanguage != language {
            if listLanguage != nil {
                movies.reset()
                television.reset()
            }
            listLanguage = language
        }
        let model = list(kind)
        if refresh {
            await model.start { try await self.page(kind, number: $0, language: language, session: session, refresh: true) }
        } else {
            await model.resume { try await self.page(kind, number: $0, language: language, session: session, refresh: false) }
        }
    }

    func synchronize(_ kinds: [MediaKind] = [.movie, .tv], language: AppLanguage, session: SessionModel) async {
        guard let account = session.account, !Task.isCancelled else { return }
        syncTask?.cancel()
        let syncID = UUID()
        self.syncID = syncID
        for kind in kinds {
            invalidateMembership(kind)
            list(kind).reset()
        }
        let versions = membershipVersions

        let task = Task {
            for kind in kinds {
                guard !Task.isCancelled else { return }
                do {
                    try await sync(kind, language: language, account: account, version: versions[kind])
                } catch is CancellationError {
                    return
                } catch {
                    guard !Task.isCancelled else { return }
                    session.handleAccountError(error, sessionID: account.id)
                }
            }
        }
        syncTask = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
        if self.syncID == syncID { syncTask = nil }
    }

    func page(_ kind: MediaKind, number: Int, language: AppLanguage, session: SessionModel, refresh: Bool) async throws -> Page<CatalogItem> {
        try Task.checkCancellation()
        guard let account = session.account else { throw CancellationError() }
        if number == 1 {
            if refresh {
                invalidateMembership(kind)
            } else if let cached = firstPages[kind], cached.language == language {
                return cached.page
            }
        }

        let scope = self.scope
        let version = membershipVersions[kind]
        do {
            let page = try await repository.watchlist(kind, session: account, page: number, language: language)
            try Task.checkCancellation()
            guard scope == self.scope else { throw CancellationError() }
            guard page.number == number else { throw AppError.invalidResponse }

            if version == membershipVersions[kind] {
                let ids = Set(page.items.map(\.id))
                if number == 1, page.total <= 1 {
                    replaceMembership(kind, with: ids)
                } else {
                    rememberSaved(ids)
                }
                if number == 1 { firstPages[kind] = LocalizedPage(page: page, language: language) }
            }
            return page
        } catch {
            if scope == self.scope, !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    func loadMembership(_ id: MediaID, session: SessionModel) async throws {
        guard let account = session.account, membership(id) == nil, !isUpdating(id),
              checking.insert(id).inserted else { return }
        let scope = self.scope
        let version = membershipVersions[id.kind]
        defer { if scope == self.scope { checking.remove(id) } }

        do {
            let saved = try await repository.contains(id, session: account)
            try Task.checkCancellation()
            guard scope == self.scope, version == membershipVersions[id.kind], membership(id) == nil, !isUpdating(id) else { return }
            if saved { savedIDs.insert(id) } else { unsavedIDs.insert(id) }
        } catch {
            if scope == self.scope, !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    @discardableResult
    func setSaved(_ saved: Bool, id: MediaID, session: SessionModel) async throws -> Bool {
        guard let account = session.account, !session.busy, !isUpdating(id) else { return false }
        let scope = self.scope
        let task = Task {
            try Task.checkCancellation()
            guard scope == self.scope, !session.busy else { throw CancellationError() }
            try await repository.setWatchlist(saved, id: id, session: account)
            guard scope == self.scope else { throw CancellationError() }

            // A write can shift the page boundaries of an in-progress scan.
            membershipVersions[id.kind] = UUID()
            firstPages[id.kind] = nil
            if saved {
                savedIDs.insert(id)
                unsavedIDs.remove(id)
            } else {
                savedIDs.remove(id)
                unsavedIDs.insert(id)
            }

            let list = list(id.kind)
            if !saved, list.next == nil {
                list.remove(id: id)
            } else {
                // A mutation can shift rows across server pages. Reload the first page
                // when this library is visible, and let ordinary pagination continue.
                list.reset()
            }
        }
        pendingWrites[id] = task
        defer { if scope == self.scope { pendingWrites[id] = nil } }

        do {
            try await task.value
            return true
        } catch {
            if scope == self.scope { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    func reset() {
        syncTask?.cancel()
        syncTask = nil
        syncID = UUID()
        for task in pendingWrites.values { task.cancel() }
        pendingWrites.removeAll()
        checking.removeAll()
        membershipVersions.removeAll()
        firstPages.removeAll()
        savedIDs.removeAll()
        unsavedIDs.removeAll()
        completeKinds.removeAll()
        movies.reset()
        television.reset()
        scope = UUID()
    }

    private func sync(_ kind: MediaKind, language: AppLanguage, account: AccountSession, version: UUID?) async throws {
        var seen = Set<MediaID>()
        var expectedTotal: Int?
        var stable = true

        // Read at most eight pages per kind. The library can still page farther.
        for number in 1...8 {
            guard version == membershipVersions[kind] else { return }
            let page = try await repository.watchlist(kind, session: account, page: number, language: language)
            try Task.checkCancellation()
            guard version == membershipVersions[kind] else { return }
            guard page.number == number else { throw AppError.invalidResponse }

            let ids = Set(page.items.map(\.id))
            stable = stable && (expectedTotal == nil || expectedTotal == page.total)
                && ids.count == page.items.count && seen.isDisjoint(with: ids)
            expectedTotal = page.total
            seen.formUnion(ids)
            rememberSaved(ids)

            if number == 1 {
                firstPages[kind] = LocalizedPage(page: page, language: language)
            }
            if page.next == nil {
                if stable, page.number >= page.total { replaceMembership(kind, with: seen) }
                return
            }
        }
    }

    private func rememberSaved(_ ids: Set<MediaID>) {
        if !ids.isSubset(of: savedIDs) { savedIDs.formUnion(ids) }
        if !unsavedIDs.isDisjoint(with: ids) { unsavedIDs.subtract(ids) }
    }

    private func invalidateMembership(_ kind: MediaKind) {
        membershipVersions[kind] = UUID()
        firstPages[kind] = nil
        savedIDs = savedIDs.filter { $0.kind != kind }
        unsavedIDs = unsavedIDs.filter { $0.kind != kind }
        completeKinds.remove(kind)
    }

    private func replaceMembership(_ kind: MediaKind, with ids: Set<MediaID>) {
        savedIDs = savedIDs.filter { $0.kind != kind }.union(ids)
        unsavedIDs = unsavedIDs.filter { $0.kind != kind }
        completeKinds.insert(kind)
    }
}
