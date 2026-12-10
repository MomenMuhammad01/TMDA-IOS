import Foundation
import Observation

@MainActor
@Observable
final class WatchlistModel {
    private(set) var revision = UUID()
    private(set) var membership: [MediaID: Bool] = [:]
    private(set) var updating = Set<MediaID>()
    @ObservationIgnored private let repository: any AccountRepository
    @ObservationIgnored private var readingMembership = Set<MediaID>()

    init(repository: any AccountRepository) {
        self.repository = repository
    }

    func page(_ kind: MediaKind, number: Int, language: AppLanguage, session: SessionModel) async throws -> Page<CatalogItem> {
        guard let account = session.account else { throw CancellationError() }
        do {
            let response = try await repository.watchlist(kind, session: account, page: number, language: language)
            try Task.checkCancellation()
            guard session.account?.id == account.id else { throw CancellationError() }
            return response
        } catch {
            session.handleAccountError(error, sessionID: account.id)
            throw error
        }
    }

    func loadMembership(_ id: MediaID, session: SessionModel) async throws {
        guard let account = session.account, membership[id] == nil, !updating.contains(id),
              readingMembership.insert(id).inserted else { return }
        defer { readingMembership.remove(id) }
        do {
            let saved = try await repository.contains(id, session: account)
            try Task.checkCancellation()
            guard session.account?.id == account.id, membership[id] == nil, !updating.contains(id) else { return }
            membership[id] = saved
        } catch {
            session.handleAccountError(error, sessionID: account.id)
            throw error
        }
    }

    func changeSaved(id: MediaID, remove: Bool, session: SessionModel) async throws {
        guard let account = session.account, !session.busy, updating.insert(id).inserted else { return }
        defer { updating.remove(id) }
        do {
            let saved: Bool
            if remove {
                saved = false
            } else if let current = membership[id] {
                saved = !current
            } else {
                saved = !(try await repository.contains(id, session: account))
            }
            try Task.checkCancellation()
            guard session.account?.id == account.id, !session.busy else { return }
            try await repository.setWatchlist(saved, id: id, session: account)
            guard session.account?.id == account.id else { return }
            membership[id] = saved
            revision = UUID()
        } catch {
            session.handleAccountError(error, sessionID: account.id)
            throw error
        }
    }

    func reset() {
        membership.removeAll()
        revision = UUID()
    }
}
