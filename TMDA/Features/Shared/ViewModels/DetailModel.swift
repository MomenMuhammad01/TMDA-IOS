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
    @ObservationIgnored private var completedAttempt: Int?

    private let fetch: (AppLanguage) async throws -> Value

    init(fetch: @escaping (AppLanguage) async throws -> Value) {
        self.fetch = fetch
    }

    func load(_ language: AppLanguage, attempt: Int = 0) async {
        guard !Task.isCancelled else { return }
        if self.language == language, completedAttempt == attempt { return }
        let generation = UUID()
        self.generation = generation
        self.language = language
        state = .loading
        completedAttempt = nil
        do {
            let value = try await fetch(language)
            try Task.checkCancellation()
            guard self.generation == generation else { return }
            state = .loaded(value)
            completedAttempt = attempt
        } catch is CancellationError {
            return
        } catch {
            guard self.generation == generation, !Task.isCancelled else { return }
            state = .failed(error.tmdbMessageKey)
            completedAttempt = attempt
        }
    }
}
