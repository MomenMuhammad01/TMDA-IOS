import SwiftUI

enum ScrollPagination {
    static let threshold = 0.8

    nonisolated static func shouldLoad(offset: CGFloat, content: CGFloat, viewport: CGFloat, threshold: Double) -> Bool {
        guard viewport > 0 else { return false }
        let distance = max(0, content - viewport)
        return max(0, offset) >= distance * threshold
    }
}

private struct PaginatedContent<Item: Identifiable & Sendable>: ViewModifier where Item.ID: Sendable {
    @Environment(\.appLanguage) private var language
    @State private var request: Trigger?
    @State private var retry = 0
    @State private var lastRetry = 0

    let model: PagedModel<Item>
    let enabled: Bool
    let threshold: Double
    let fetch: PagedModel<Item>.Fetch

    private struct Request: Equatable, Sendable {
        let generation: UUID
        let page: Int
    }

    private struct Trigger: Equatable {
        let request: Request
        let id = UUID()
    }

    func body(content: Content) -> some View {
        let next = model.next
        let generation = model.generation
        let ready = enabled && !model.loading && model.error == nil
        let margin = Theater.gutter
        let threshold = threshold
        VStack(spacing: 0) {
            content
                .onGeometryChange(for: Request?.self) { proxy in
                    let space = NamedCoordinateSpace.scrollView(axis: .vertical)
                    guard ready, let next, next > 1, let viewport = proxy.bounds(of: space) else { return nil }
                    let frame = proxy.frame(in: space)
                    guard ScrollPagination.shouldLoad(
                        offset: margin - frame.minY,
                        content: frame.height + 2 * margin,
                        viewport: viewport.height,
                        threshold: threshold
                    ) else { return nil }
                    return Request(generation: generation, page: next)
                } action: { candidate in
                    if let candidate { request = Trigger(request: candidate) }
                }
            if enabled, model.loading {
                ProgressView { Text(verbatim: language.text("Loading")) }
                    .frame(maxWidth: .infinity)
                    .padding(18)
            } else if enabled, let error = model.error {
                StateMessage(titleKey: "Couldn’t Load", bodyKey: error, symbol: "arrow.clockwise.circle") {
                    retry += 1
                }
            }
        }
        .task(id: enabled ? request : nil) {
            guard enabled, let target = request?.request else { return }
            await model.loadAutomatically(page: target.page, generation: target.generation, fetch: fetch)
        }
        .task(id: enabled ? retry : 0) {
            guard enabled, retry != lastRetry, model.error != nil else { return }
            lastRetry = retry
            await model.loadNext(fetch: fetch)
        }
    }
}

extension View {
    func paginated<Item>(by model: PagedModel<Item>, enabled: Bool = true,
                         threshold: Double = ScrollPagination.threshold, fetch: @escaping PagedModel<Item>.Fetch) -> some View {
        modifier(PaginatedContent(model: model, enabled: enabled, threshold: threshold, fetch: fetch))
    }
}
