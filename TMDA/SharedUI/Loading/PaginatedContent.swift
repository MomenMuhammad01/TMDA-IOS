import SwiftUI

enum ScrollPagination {
    static let threshold = 0.8

    nonisolated static func shouldLoad(offset: CGFloat, content: CGFloat, viewport: CGFloat, threshold: Double) -> Bool {
        guard viewport > 0, content > 0 else { return false }
        let distance = max(0, content - viewport)
        if distance == 0 { return true }
        // The rubber-band offset can extend past the real end while pages are appended.
        return offset >= distance * threshold && offset <= distance + 1
    }
}

private struct PaginationTrigger<Item: Identifiable & Sendable>: ViewModifier where Item.ID: Sendable {
    @State private var request: Request?

    let model: PagedModel<Item>
    let enabled: Bool
    let threshold: Double
    let fetch: PagedModel<Item>.Fetch

    private struct PageRequest: Equatable, Sendable {
        let generation: UUID
        let page: Int
    }

    private struct Request: Equatable {
        let target: PageRequest
        let id = UUID()
    }

    func body(content: Content) -> some View {
        let next = model.next
        let generation = model.generation
        let ready = enabled && !model.loading && model.error == nil

        content
            .onScrollGeometryChange(for: PageRequest?.self) { geometry in
                guard ready, let next, next > 1, geometry.contentSize.height > 0 else { return nil }
                let insets = geometry.contentInsets
                let height = geometry.contentSize.height + insets.top + insets.bottom
                let viewport = geometry.containerSize.height
                guard ScrollPagination.shouldLoad(
                    offset: geometry.contentOffset.y + insets.top, content: height, viewport: viewport,
                    threshold: threshold
                ) else { return nil }
                return PageRequest(generation: generation, page: next)
            } action: { _, candidate in
                if let candidate { request = Request(target: candidate) }
            }
            .task(id: enabled ? request : nil) {
                guard enabled, let target = request?.target else { return }
                await model.loadAutomatically(page: target.page, generation: target.generation, fetch: fetch)
            }
    }
}

struct PaginationStatus<Item: Identifiable & Sendable>: View where Item.ID: Sendable {
    @Environment(\.appLanguage) private var language
    @State private var retry = 0
    @State private var lastRetry = 0

    let model: PagedModel<Item>
    let fetch: PagedModel<Item>.Fetch

    var body: some View {
        Group {
            if model.loading {
                ProgressView { Text(verbatim: language.text("Loading")) }
                    .frame(maxWidth: .infinity)
                    .padding(18)
            } else if let error = model.error {
                StateMessage(titleKey: "Couldn’t Load", bodyKey: error, symbol: "arrow.clockwise.circle") {
                    retry += 1
                }
            }
        }
        .task(id: retry) {
            guard retry != lastRetry, model.error != nil else { return }
            lastRetry = retry
            await model.loadNext(fetch: fetch)
        }
    }
}

extension View {
    func paginated<Item>(by model: PagedModel<Item>, enabled: Bool = true,
                         threshold: Double = ScrollPagination.threshold, fetch: @escaping PagedModel<Item>.Fetch) -> some View {
        modifier(PaginationTrigger(model: model, enabled: enabled, threshold: threshold, fetch: fetch))
    }
}
