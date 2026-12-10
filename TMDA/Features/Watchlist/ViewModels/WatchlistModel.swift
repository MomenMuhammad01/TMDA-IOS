import Foundation
import Observation

@MainActor
@Observable
final class WatchlistModel {
    @MainActor
    @Observable
    final class Entry {
        fileprivate(set) var saved: Bool?
        fileprivate(set) var updating = false
        let session: UUID

        fileprivate init(saved: Bool?, session: UUID) {
            self.saved = saved
            self.session = session
        }
    }

    struct Change {
        let revision: Int
        let saved: Bool
    }

    private struct WeakEntry {
        weak var value: Entry?
    }

    private struct Snapshot {
        var ids = Set<MediaID>()
        var complete = false
        var reconciledRevision = 0
        var language: AppLanguage?
        var pages: [Int: Page<CatalogItem>] = [:]
    }

    private(set) var session = UUID()
    private(set) var updating = Set<MediaID>()
    private(set) var changes: [MediaID: Change] = [:]
    @ObservationIgnored private let repository: any WatchlistRepository
    @ObservationIgnored private var snapshots: [MediaKind: Snapshot] = [:]
    @ObservationIgnored private var targeted: [MediaID: Bool] = [:]
    @ObservationIgnored private var entries: [MediaID: WeakEntry] = [:]
    @ObservationIgnored private var entryInsertions = 0
    @ObservationIgnored private var reads: [MediaID: Task<Bool, Error>] = [:]
    @ObservationIgnored private var writes: [MediaID: Task<Void, Error>] = [:]
    @ObservationIgnored private var syncs: [MediaKind: Task<Void, Never>] = [:]
    @ObservationIgnored private var syncIDs: [MediaKind: UUID] = [:]
    @ObservationIgnored private var revision = 0
    // At most two concurrent requests, and at most this many pages per kind
    // during automatic synchronization. Open libraries can still reach page 500.
    private let syncPageLimit: Int

    init(repository: any WatchlistRepository, syncPageLimit: Int = 8) {
        self.repository = repository
        self.syncPageLimit = syncPageLimit
    }

    func entry(for id: MediaID) -> Entry {
        if let entry = entries[id]?.value { return entry }
        entryInsertions += 1
        if entryInsertions.isMultiple(of: 128) {
            entries = entries.filter { $0.value.value != nil }
        }
        let entry = Entry(saved: membership(id), session: session)
        entry.updating = updating.contains(id)
        entries[id] = WeakEntry(value: entry)
        return entry
    }

    func membership(_ id: MediaID) -> Bool? {
        if let change = changes[id], change.revision > (snapshots[id.kind]?.reconciledRevision ?? 0) {
            return change.saved
        }
        if let saved = targeted[id] { return saved }
        if snapshots[id.kind]?.ids.contains(id) == true { return true }
        return snapshots[id.kind]?.complete == true ? false : nil
    }

    func synchronize(language: AppLanguage, session: SessionModel, refresh: Bool = false) async {
        await withTaskGroup(of: Void.self) { group in
            for kind in [MediaKind.movie, .tv] {
                group.addTask { await self.synchronize(kind, language: language, session: session, refresh: refresh) }
            }
        }
    }

    func synchronize(_ kind: MediaKind, language: AppLanguage, session: SessionModel, refresh: Bool) async {
        guard let account = session.account, !Task.isCancelled else { return }
        if !refresh, let snapshot = snapshots[kind], snapshot.language == language,
           snapshot.complete || snapshot.pages.count == syncPageLimit { return }
        let generation = self.session
        let startRevision = revision
        let syncID = UUID()
        syncs[kind]?.cancel()
        syncIDs[kind] = syncID
        snapshots[kind]?.complete = false
        if refresh || snapshots[kind]?.language != language {
            snapshots[kind]?.pages.removeAll()
        }
        updateEntries(kind: kind)

        let task = Task {
            do {
                var ids = Set<MediaID>()
                var pages: [Int: Page<CatalogItem>] = [:]
                var number = 1
                var total: Int?
                var stable = true
                while number <= syncPageLimit {
                    let page = try await repository.watchlist(kind, session: account, page: number, language: language)
                    try Task.checkCancellation()
                    guard generation == self.session, syncIDs[kind] == syncID else { return }
                    guard page.number == number else { throw AppError.invalidResponse }
                    let pageIDs = page.items.map(\.id)
                    let previousCount = ids.count
                    ids.formUnion(pageIDs)
                    stable = stable && (total == nil || total == page.total)
                        && ids.count == previousCount + pageIDs.count
                    total = page.total
                    let changedDuringSync = revision != startRevision && changes.contains {
                        $0.key.kind == kind && $0.value.revision > startRevision
                    }
                    if stable && !changedDuringSync {
                        pages[number] = page
                    } else {
                        // An insert or removal can shift every subsequent page.
                        pages.removeAll()
                    }
                    snapshots[kind, default: Snapshot()].ids.formUnion(pageIDs)
                    if number == 1 { snapshots[kind]?.language = language }
                    snapshots[kind]?.pages = pages
                    for id in pageIDs { updateEntry(id) }

                    guard let next = page.next else {
                        // TMDB does not expose pages beyond its page-500 boundary.
                        if page.number >= page.total, stable, !changedDuringSync {
                            snapshots[kind] = Snapshot(
                                ids: ids, complete: true, reconciledRevision: startRevision,
                                language: language, pages: pages
                            )
                            targeted = targeted.filter { $0.key.kind != kind }
                        }
                        updateEntries(kind: kind)
                        return
                    }
                    number = next
                }
            } catch {
                guard !Task.isCancelled, generation == self.session, syncIDs[kind] == syncID else { return }
                session.handleAccountError(error, sessionID: account.id)
            }
        }
        syncs[kind] = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
        if syncIDs[kind] == syncID {
            syncs[kind] = nil
            syncIDs[kind] = nil
        }
    }

    func page(_ kind: MediaKind, number: Int, language: AppLanguage, session: SessionModel, refresh: Bool) async throws -> Page<CatalogItem> {
        guard let account = session.account else { throw CancellationError() }
        if !refresh, snapshots[kind]?.language == language, let cached = snapshots[kind]?.pages[number] {
            return cached
        }
        let generation = self.session
        let startRevision = revision
        do {
            let response = try await repository.watchlist(kind, session: account, page: number, language: language)
            try Task.checkCancellation()
            guard generation == self.session else { throw CancellationError() }
            let changedDuringRequest = revision != startRevision && changes.contains {
                $0.key.kind == kind && $0.value.revision > startRevision
            }
            if response.number == number, !changedDuringRequest {
                if refresh, number == 1, response.number >= response.total, revision == startRevision {
                    snapshots[kind] = Snapshot(
                        ids: Set(response.items.map(\.id)), complete: true, reconciledRevision: startRevision,
                        language: language, pages: [number: response]
                    )
                    targeted = targeted.filter { $0.key.kind != kind }
                    updateEntries(kind: kind)
                }
                for item in response.items {
                    snapshots[kind, default: Snapshot()].ids.insert(item.id)
                    updateEntry(item.id)
                }
            }
            return response
        } catch {
            if generation == self.session, !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    func loadMembership(_ id: MediaID, session: SessionModel) async throws {
        guard let account = session.account, membership(id) == nil, !updating.contains(id), reads[id] == nil else { return }
        let generation = self.session
        let task = Task { try await repository.contains(id, session: account) }
        reads[id] = task
        defer { if generation == self.session { reads[id] = nil } }
        do {
            let saved = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
            try Task.checkCancellation()
            guard generation == self.session, membership(id) == nil, !updating.contains(id) else { return }
            targeted[id] = saved
            updateEntry(id)
        } catch {
            if generation == self.session, !Task.isCancelled { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    @discardableResult
    func changeSaved(id: MediaID, remove: Bool, session: SessionModel) async throws -> Bool {
        guard let account = session.account, !session.busy, updating.insert(id).inserted else { return false }
        let generation = self.session
        entries[id]?.value?.updating = true
        defer {
            if generation == self.session {
                updating.remove(id)
                entries[id]?.value?.updating = false
                writes[id] = nil
            }
        }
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
            guard generation == self.session, !session.busy else { throw CancellationError() }
            try await repository.setWatchlist(saved, id: id, session: account)
            guard generation == self.session else { throw CancellationError() }
            revision += 1
            changes[id] = Change(revision: revision, saved: saved)
            snapshots[id.kind]?.pages.removeAll()
            updateEntry(id)
        }
        writes[id] = task
        do {
            try await task.value
            return true
        } catch {
            if generation == self.session { session.handleAccountError(error, sessionID: account.id) }
            throw error
        }
    }

    func reset() {
        for task in syncs.values { task.cancel() }
        for task in reads.values { task.cancel() }
        for task in writes.values { task.cancel() }
        syncs.removeAll()
        syncIDs.removeAll()
        reads.removeAll()
        writes.removeAll()
        changes.removeAll()
        snapshots.removeAll()
        targeted.removeAll()
        entries.removeAll()
        updating.removeAll()
        revision = 0
        session = UUID()
    }

    private func updateEntries(kind: MediaKind) {
        for id in entries.keys where id.kind == kind { updateEntry(id) }
    }

    private func updateEntry(_ id: MediaID) {
        guard let entry = entries[id]?.value else { return }
        let saved = membership(id)
        if entry.saved != saved { entry.saved = saved }
    }
}
