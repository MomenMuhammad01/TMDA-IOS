import SwiftUI

struct FeaturedRail: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false
    @State private var phase = ScrollPhase.idle
    @Binding var featuredID: MediaID?
    let items: [CatalogItem]
    let isActive: Bool
    var interval: Duration = .seconds(5)

    var body: some View {
        let reduceMotion = reduceMotion
        return VStack(spacing: 1) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 15) {
                    ForEach(items) { item in
                        NavigationLink(value: AppRoute.item(item.id)) {
                            FeatureCard(item: item)
                        }
                        .buttonStyle(.plain)
                        .containerRelativeFrame(.horizontal) { available, _ in
                            min(690, available)
                        }
                        .overlay(alignment: .topTrailing) {
                            WatchlistButton(id: item.id, placement: .card)
                                .padding(.top, 10)
                                .padding(.trailing, 6)
                        }
                        .scrollTransition(.interactive, axis: .horizontal) { view, phase in
                            view
                                .scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.967)
                                .opacity(phase.isIdentity || reduceMotion ? 1 : 0.87)
                        }
                        .id(item.id)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
            .contentMargins(.vertical, 12, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne))
            .scrollPosition(id: $featuredID)
            .scrollIndicators(.hidden)
            .onScrollPhaseChange { _, newPhase in phase = newPhase }

            if items.count > 1 {
                HStack(spacing: 7) {
                    ForEach(items) { item in
                        let selected = item.id == featuredID || (featuredID == nil && item.id == items.first?.id)
                        Capsule()
                            .fill(selected ? Theater.accent : Theater.edge)
                            .frame(width: selected ? 26 : 6, height: 5)
                            .shadow(color: selected ? Theater.brightCyan.opacity(0.75) : .clear, radius: 7)
                    }
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: featuredID)
                .accessibilityHidden(true)
            }
        }
        .onScrollVisibilityChange(threshold: 0.5) { visible = $0 }
        .onDisappear {
            visible = false
            phase = .idle
        }
        .task(id: playback) {
            guard let next = playback.next else { return }
            do {
                try await Task.sleep(for: interval)
                try Task.checkCancellation()
                withAnimation(.easeInOut(duration: 0.4)) { featuredID = next }
            } catch {
                return
            }
        }
    }

    private var playback: FeaturedPlayback {
        FeaturedPlayback(
            ids: items.map(\.id), selection: featuredID,
            visible: visible && isActive && scenePhase == .active,
            idle: phase == .idle, allowsMotion: !reduceMotion && !voiceOver
        )
    }
}

struct FeaturedPlayback: Equatable {
    let ids: [MediaID]
    let selection: MediaID?
    let visible: Bool
    let idle: Bool
    let allowsMotion: Bool

    var next: MediaID? {
        guard visible, idle, allowsMotion, ids.count > 1 else { return nil }
        let current = selection.flatMap { ids.firstIndex(of: $0) } ?? 0
        return ids[(current + 1) % ids.count]
    }
}

private struct FeatureCard: View {
    @Environment(\.appLanguage) private var language
    @ScaledMetric(relativeTo: .title2) private var height = 278.0
    let item: CatalogItem

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Theater.ink
            CinematicArtwork(item: item)
            Theater.artworkScrim

            VStack(alignment: .leading, spacing: 7) {
                Text(verbatim: item.displayTitle(language))
                    .font(.system(.title2, design: .rounded, weight: .heavy))
                    .lineLimit(3)
                HStack(spacing: 12) {
                    if let year = item.year {
                        Text(verbatim: language.number(year))
                            .font(.subheadline)
                            .monospacedDigit()
                    }
                    if let score = item.score { ScoreView(value: score) }
                }
            }
            .padding(.horizontal, 19)
            .padding(.bottom, 17)
        }
        .frame(height: min(height, 410))
        .foregroundStyle(.white)
        .clipShape(.rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Theater.prism, lineWidth: 1) }
        .shadow(color: Theater.brightCyan.opacity(0.15), radius: 10, x: -3, y: -2)
        .shadow(color: Theater.hotPink.opacity(0.16), radius: 10, x: 4, y: 5)
        .accessibilityElement(children: .combine)
    }
}
