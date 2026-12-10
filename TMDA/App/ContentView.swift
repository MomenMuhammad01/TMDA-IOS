import SwiftUI

struct ContentView: View {
    @Environment(AppServices.self) private var services
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("tmda.language") private var language = AppLanguage.systemDefault
    @AppStorage("tmda.appearance") private var appearance = AppAppearance.dark
    @State private var presentation = AppPresentation()
    @State private var selection: Destination = .movies
    @State private var searchText = ""

    private enum Destination { case movies, television, search, profile }
    var body: some View {
        @Bindable var presentation = presentation
        return Group {
            switch services.session.phase {
            case .starting:
                Image(.tmdaMark)
                    .accessibilityLabel(language.text("Loading"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { Color(.launchBackground).ignoresSafeArea() }
            case .welcome:
                NavigationStack {
                    AccessScreen(isWelcome: true, dismiss: {})
                }
            case .guest, .restoring, .account:
                tabs
            }
        }
        .allowsHitTesting(presentation.trailer == nil)
        .accessibilityHidden(presentation.trailer != nil)
        .overlay {
            if let url = presentation.trailer {
                TrailerPlayer(url: url) { presentation.trailer = nil }
            }
        }
        .sheet(item: $presentation.modal) { modal in
            NavigationStack {
                switch modal {
                case .signIn:
                    if case .restoring = services.session.phase {
                        AccountScreen(selectedLanguage: $language, appearance: $appearance)
                            .navigationTitle(language.text("Profile"))
                    } else {
                        AccessScreen(isWelcome: false, dismiss: { self.presentation.modal = nil })
                    }
                }
            }
            .environment(\.layoutDirection, language.direction)
            .environment(\.locale, language.locale)
        }
        .environment(\.appLanguage, language)
        .environment(\.locale, language.locale)
        .environment(\.layoutDirection, language.direction)
        .environment(presentation)
        .preferredColorScheme(appearance.colorScheme)
        .task {
            await services.session.restore()
        }
        .task {
            await services.loadImageConfiguration()
        }
        .task(id: scenePhase) {
            if scenePhase == .active { await services.session.refreshGuestIfNeeded() }
        }
        .task(id: isGuest) {
            if isGuest { await services.session.refreshGuestIfNeeded() }
        }
    }

    private var isGuest: Bool {
        if case .guest = services.session.phase { return true }
        return false
    }

    private var tabs: some View {
        TabView(selection: $selection) {
            Tab(value: .movies) {
                NavigationStack {
                    MoviesScreen()
                        .catalogTabRoot()
                }
            } label: {
                tabLabel("Movies", symbol: "film")
            }
            Tab(value: .television) {
                NavigationStack {
                    TVShowsScreen()
                        .catalogTabRoot()
                }
            } label: {
                tabLabel("TV Shows", symbol: "tv")
            }
            Tab(value: .search) {
                NavigationStack {
                    SearchScreen(query: $searchText)
                        .catalogTabRoot()
                }
            } label: {
                tabLabel("Search", symbol: "magnifyingglass")
            }
            Tab(value: .profile) {
                NavigationStack {
                    AccountScreen(selectedLanguage: $language, appearance: $appearance)
                        .catalogTabRoot()
                }
            } label: {
                tabLabel("Profile", symbol: "person.crop.circle")
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }

    private func tabLabel(_ key: String, symbol: String) -> some View {
        Label(language.text(key), systemImage: symbol)
            .environment(\.symbolVariants, .none)
    }
}
