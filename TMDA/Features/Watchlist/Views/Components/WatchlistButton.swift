import SwiftUI

struct WatchlistButton: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    @State private var problem: String?
    let id: MediaID
    var placement: Placement = .detail

    enum Placement {
        case detail, card, savedCard

        var identifier: String {
            switch self {
            case .detail: "title-watchlist"
            case .card: "card-watchlist"
            case .savedCard: "remove-watchlist"
            }
        }
    }

    var body: some View {
        let session = services.session
        let model = session.watchlist
        let saved = model.membership[id]
        let saving = model.updating.contains(id)
        let size: CGFloat = placement == .detail ? 56 : 44
        let iconWidth: CGFloat = placement == .detail ? 30 : 20

        Button {
            guard session.account != nil else {
                presentation.modal = .signIn
                return
            }
            Task {
                do {
                    try await model.changeSaved(id: id, remove: placement == .savedCard, session: session)
                } catch is CancellationError {
                    return
                } catch {
                    problem = error.tmdbMessageKey
                }
            }
        } label: {
            Group {
                if saving {
                    ProgressView().controlSize(.small)
                } else {
                    SaveMark(saved: saved == true || placement == .savedCard)
                        .frame(width: iconWidth, height: iconWidth * 1.12)
                        .shadow(color: .black.opacity(0.8), radius: 2, y: 1)
                }
            }
            .foregroundStyle(Theater.accent)
            .frame(width: size, height: size)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(saving || session.busy)
        .accessibilityLabel(language.text(saved == true || placement == .savedCard ? "Remove from Watchlist" : "Add to Watchlist"))
        .accessibilityIdentifier(placement == .card ? "card-watchlist-\(id.kind.rawValue)-\(id.value)" : placement.identifier)
        .sensoryFeedback(.success, trigger: saved) { old, new in old != nil && old != new }
        .task(id: session.account?.id) {
            guard placement != .savedCard else { return }
            // A tap can still resolve membership if a background lookup fails.
            try? await model.loadMembership(id, session: session)
        }
        .alert(language.text("Watchlist"), isPresented: Binding(
            get: { problem != nil }, set: { if !$0 { problem = nil } }
        )) {
            Button(language.text("OK"), role: .cancel) { problem = nil }
        } message: {
            Text(verbatim: language.text(problem ?? ""))
        }
    }

}
