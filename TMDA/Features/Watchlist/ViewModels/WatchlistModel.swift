import Foundation
import Observation

@MainActor
@Observable
final class WatchlistModel {
    private(set) var scope = UUID()
    private(set) var edits: [MediaID: Bool] = [:]
    private var savedIDs = Set<MediaID>()
    private var unsavedIDs = Set<MediaID>()
    private var completeKinds = Set<MediaKind>()
    private var pendingWrites: [MediaID: Task<Void, Error>] = [:]
    private var syncTask: Task<Void, Never>?
    @ObservationIgnored private var syncID = UUID()
    @ObservationIgnored private var changedKinds = Set<MediaKind>()
    @ObservationIgnored private var checking = Set<MediaID>()
    @ObservationIgnored private var firstPages: [MediaKind: LocalizedPage<CatalogItem>] = [:]
    private let repository: any WatchlistRepository

    init(repository: any WatchlistRepository) {
        self.repository = repository
    }

    var isSyncing: Bool { syncTask != nil }
    var hasPendingWrites: Bool { !pendingWrites.isEmpty }

    func isUpdating(_ id: MediaID) -> Bool { pendingWrites[id] != nil }

    func membership(_ id: MediaID) -> Bool? {
        if let edit = edits[id] { return edit }
        if savedIDs.contains(id) { return true }
        return unsavedIDs.contains(id) || completeKinds.contains(id.kind) ? false : nil
    }

    func synchronize(_ kinds: [MediaKind] = [.movie, .tv], language: AppLanguage, session: SessionModel) async {
        guard let account = session.account, !Task.isCancelled else { return }
        syncTask?.cancel()
        let syncID = UUID()
        self.syncID = syncID
        changedKinds.removeAll()

        let task = Task {
            for kind in kinds {
                guard !Task.isCancelled else { return }
                do {
                    try await sync(kind, language: language, account: account)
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
        guard let account = session.account else { throw CancellationError() }
        if !refresh, number == 1, let cached = firstPages[kind], cached.language == language {
            return Page(
                items: cached.page.items.filter { edits[$0.id] != false },
                number: cached.page.number, total: cached.page.total
            )
        }

        let scope = self.scope
        let editsBeforeFetch = edits
        do {
            let page = try await repository.watchlist(kind, session: account, page: number, language: language)
            try Task.checkCancellation()
            guard scope == self.scope else { throw CancellationError() }
            guard page.number == number else { throw AppError.invalidResponse }

            if edits == editsBeforeFetch {
                let ids = Set(page.items.map(\.id))
                if refresh, number == 1 {
                    if isSyncing { changedKinds.insert(kind) }
                    firstPages[kind] = LocalizedPage(page: page, language: language)
                    if page.total <= 1 {
                        replaceMembership(kind, with: ids)
                    } else {
                        completeKinds.remove(kind)
                        rememberSaved(ids)
                    }
                } else {
                    rememberSaved(ids)
                }
            }

            let items = page.items.filter { edits[$0.id] != false }
            return Page(items: items, number: page.number, total: page.total)
        } catch {
            if scope == self.scope, !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    func loadMembership(_ id: MediaID, session: SessionModel) async throws {
        guard let account = session.account, membership(id) == nil, !isUpdating(id),
              checking.insert(id).inserted else { return }
        let scope = self.scope
        defer { if scope == self.scope { checking.remove(id) } }

        do {
            let saved = try await repository.contains(id, session: account)
            try Task.checkCancellation()
            guard scope == self.scope, membership(id) == nil, !isUpdating(id) else { return }
            if saved { savedIDs.insert(id) } else { unsavedIDs.insert(id) }
        } catch {
            if scope == self.scope, !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    @discardableResult
    func changeSaved(id: MediaID, remove: Bool, session: SessionModel) async throws -> Bool {
        guard let account = session.account, !session.busy, !isUpdating(id) else { return false }
        let scope = self.scope
        let task = Task {
            let saved: Bool
            if remove {
                saved = false
            } else if let current = membership(id) {
                saved = !current
            } else {
                saved = !(try await repository.contains(id, session: account))
            }

            try Task.checkCancellation()
            guard scope == self.scope, !session.busy else { throw CancellationError() }
            try await repository.setWatchlist(saved, id: id, session: account)
            guard scope == self.scope else { throw CancellationError() }

            // A write can shift the page boundaries of an in-progress scan.
            if isSyncing { changedKinds.insert(id.kind) }
            firstPages[id.kind] = nil
            edits[id] = saved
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
        changedKinds.removeAll()
        firstPages.removeAll()
        savedIDs.removeAll()
        unsavedIDs.removeAll()
        completeKinds.removeAll()
        edits.removeAll()
        scope = UUID()
    }

    private func sync(_ kind: MediaKind, language: AppLanguage, account: AccountSession) async throws {
        completeKinds.remove(kind)
        firstPages[kind] = nil
        var seen = Set<MediaID>()
        var expectedTotal: Int?
        var stable = true

        // Read at most eight pages per kind. The library can still page farther.
        for number in 1...8 {
            guard !changedKinds.contains(kind) else { return }
            let page = try await repository.watchlist(kind, session: account, page: number, language: language)
            try Task.checkCancellation()
            guard !changedKinds.contains(kind) else { return }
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

    private func replaceMembership(_ kind: MediaKind, with ids: Set<MediaID>) {
        savedIDs = savedIDs.filter { $0.kind != kind }.union(ids)
        unsavedIDs = unsavedIDs.filter { $0.kind != kind }
        edits = edits.filter { $0.key.kind != kind }
        completeKinds.insert(kind)
    }
}
