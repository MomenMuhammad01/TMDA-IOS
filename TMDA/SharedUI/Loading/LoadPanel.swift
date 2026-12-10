import SwiftUI

struct LoadPanel<Value: Sendable, Content: View>: View {
    @Environment(\.appLanguage) private var language
    let model: DetailModel<Value>
    let load: (AppLanguage) async throws -> Value
    @ViewBuilder let content: (Value) -> Content
    @State private var attempt = 0

    var body: some View {
        Group {
            switch model.language == language ? model.state : .loading {
            case .loading:
                ProgressView { Text(verbatim: language.text("Loading")) }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(30)
            case .loaded(let value):
                content(value)
            case .failed(let key):
                StateMessage(titleKey: "Couldn’t Load", bodyKey: key, symbol: "arrow.clockwise.circle") {
                    attempt += 1
                }
                .frame(maxHeight: .infinity)
            }
        }
        .task(id: LoadKey(language: language, attempt: attempt)) {
            await model.load(language, attempt: attempt) { try await load(language) }
        }
    }

    private struct LoadKey: Hashable {
        let language: AppLanguage
        let attempt: Int
    }
}
