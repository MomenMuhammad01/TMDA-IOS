import SwiftUI

struct WatchlistButton: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    @State private var problem: String?
    @State private var entry: WatchlistModel.Entry?
    @State private var feedback = 0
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
        let activeEntry = session.account != nil && entry?.session == model.session ? entry : nil
        let saved = activeEntry?.saved
        let saving = activeEntry?.updating ?? false
        let size: CGFloat = placement == .detail ? 56 : 44
        let iconWidth: CGFloat = placement == .detail ? 30 : 20

        Button {
            guard session.account != nil else {
                presentation.modal = .signIn
                return
            }
            Task {
                do {
                    if try await model.changeSaved(id: id, remove: placement == .savedCard, session: session) {
                        feedback += 1
                    }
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
        .sensoryFeedback(.success, trigger: feedback)
        .task(id: model.session) {
            guard session.account != nil else {
                entry = nil
                problem = nil
                return
            }
            entry = model.entry(for: id)
            if placement == .detail {
                try? await model.loadMembership(id, session: session)
            }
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

private struct SaveMark: View {
    let saved: Bool

    // The prism's translucent center is designed for long borders.
    private let colors = LinearGradient(
        colors: [Theater.brightCyan, Theater.hotPink],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    var body: some View {
        if saved {
            Ribbon().fill(colors)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Theater.background)
                        .offset(y: -3)
                }
        } else {
            Ribbon().stroke(
                colors,
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
            )
        }
    }

    private struct Ribbon: Shape {
        func path(in rect: CGRect) -> Path {
            let width = rect.width
            let height = rect.height
            let left = 0.17 * width
            let right = 0.83 * width
            let top = 0.09 * height
            let corner = 0.18 * width

            var path = Path()
            path.move(to: CGPoint(x: left, y: 0.88 * height))
            path.addLine(to: CGPoint(x: left, y: top + corner))
            path.addQuadCurve(
                to: CGPoint(x: left + corner, y: top),
                control: CGPoint(x: left, y: top)
            )
            path.addLine(to: CGPoint(x: right - corner, y: top))
            path.addQuadCurve(
                to: CGPoint(x: right, y: top + corner),
                control: CGPoint(x: right, y: top)
            )
            path.addLine(to: CGPoint(x: right, y: 0.88 * height))
            path.addLine(to: CGPoint(x: 0.5 * width, y: 0.67 * height))
            path.closeSubpath()
            return path
        }
    }
}
