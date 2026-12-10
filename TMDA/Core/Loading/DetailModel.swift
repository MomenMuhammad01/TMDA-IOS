import Foundation
import Observation

enum LoadState<Value> {
    case loading
    case loaded(Value)
    case failed(String)
}

@MainActor
@Observable
final class DetailModel<Value: Sendable> {
    private(set) var language: AppLanguage?
    private(set) var state: LoadState<Value> = .loading
    @ObservationIgnored private var generation = UUID()

    func load(_ language: AppLanguage, fetch: () async throws -> Value) async {
        let generation = UUID()
        self.generation = generation
        self.language = language
        state = .loading
        do {
            let value = try await fetch()
            try Task.checkCancellation()
            guard self.generation == generation else { return }
            state = .loaded(value)
        } catch is CancellationError {
            return
        } catch {
            guard self.generation == generation, !Task.isCancelled else { return }
            state = .failed(error.tmdbMessageKey)
        }
    }
}
