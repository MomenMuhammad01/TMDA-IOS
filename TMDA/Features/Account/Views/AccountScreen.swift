import SwiftUI

struct AccountScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    @Binding var selectedLanguage: AppLanguage
    @Binding var appearance: AppAppearance
    @State private var settingsSheet: SettingsSheet?
    @State private var confirmSignOut = false
    @State private var confirmLocalSignOut = false

    private enum SettingsSheet: String, Identifiable {
        case language, appearance
        var id: Self { self }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                accountPanel
                if let account = services.session.account {
                    watchlists
                    BrowserLink(destination: URL(string: "https://www.themoviedb.org/settings/profile")!) {
                        AccountMenuRow(key: "Edit Profile on TMDB", symbol: "arrow.up.right.square")
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(language.text("Opens the TMDB website"))
                    .accessibilityValue(account.profile.username)
                }
                settings
            }
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .theaterScreen()
        .sheet(item: $settingsSheet) { sheet in
            Group {
                switch sheet {
                case .language:
                    LanguageScreen(selection: selectedLanguage) { option in
                        settingsSheet = nil
                        selectedLanguage = option
                    }
                case .appearance:
                    AppearanceScreen(selection: appearance) { option in
                        settingsSheet = nil
                        appearance = option
                    }
                }
            }
            .preferredColorScheme(appearance.colorScheme)
        }
        .refreshable {
            await services.session.refresh()
            await services.watchlist.refreshMembership(language: language, refreshLists: true)
        }
    }

    private var accountPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch services.session.phase {
            case .account(let account):
                AccountProfileHeader(profile: account.profile)
                Button(role: .destructive) { confirmSignOut = true } label: {
                    Label(language.text("Sign Out"), systemImage: "rectangle.portrait.and.arrow.right")
                        .frame(minHeight: 30)
                }
                .buttonStyle(.bordered)
                .disabled(services.session.busy || services.watchlist.hasPendingWrites)
                .accessibilityIdentifier("sign-out")
                .confirmationDialog(language.text("Sign Out"), isPresented: $confirmSignOut, titleVisibility: .visible) {
                    Button(language.text("Sign Out"), role: .destructive) {
                        Task { await services.session.signOut() }
                    }
                    .accessibilityIdentifier("confirm-sign-out")
                    Button(language.text("Cancel"), role: .cancel) {}
                } message: {
                    Text(verbatim: language.text("Your TMDB watchlist stays with your account."))
                }
            case .restoring:
                Label(language.text("Restore Your Session"), systemImage: "person.crop.circle.badge.clock")
                    .font(.headline)
                if services.session.busy {
                    ProgressView { Text(verbatim: language.text("Loading")) }
                } else {
                    Button(language.text("Try Again")) {
                        Task { await services.session.restore() }
                    }
                    .buttonStyle(NeonButtonStyle(primary: true))
                }
            case .guest:
                Label(language.text("Browsing as Guest"), systemImage: "person.crop.circle")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .accessibilityIdentifier("guest-profile")
                Text(verbatim: language.text("Sign in to see the movies and TV shows you’ve saved."))
                    .foregroundStyle(.secondary)
                Button(language.text("Sign In")) { presentation.modal = .signIn }
                    .buttonStyle(NeonButtonStyle(primary: true))
                    .accessibilityIdentifier("profile-sign-in")
                if services.session.guestError != nil {
                    Text(verbatim: language.text("Guest session couldn’t be refreshed. You can still browse public titles."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button(language.text("Retry Guest Session")) {
                        Task { await services.session.refreshGuestIfNeeded() }
                    }
                    .buttonStyle(.bordered)
                }
            case .starting, .welcome:
                EmptyView()
            }

            if let error = services.session.error {
                Text(verbatim: language.text(error))
                    .font(.subheadline)
                    .foregroundStyle(Theater.secondaryAccent)
                if canForgetSession {
                    Button(language.text("Sign Out on This Device"), role: .destructive) {
                        confirmLocalSignOut = true
                    }
                    .buttonStyle(.bordered)
                    .disabled(services.session.busy)
                    .accessibilityIdentifier("local-sign-out")
                    .confirmationDialog(
                        language.text("Sign Out on This Device"), isPresented: $confirmLocalSignOut, titleVisibility: .visible
                    ) {
                        Button(language.text("Sign Out on This Device"), role: .destructive) {
                            Task { await services.session.signOut(localOnly: true) }
                        }
                        .accessibilityIdentifier("confirm-local-sign-out")
                        Button(language.text("Cancel"), role: .cancel) {}
                    } message: {
                        Text(verbatim: language.text("The TMDB session may remain active on the server."))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(19)
        .theaterPanel()
    }

    private var canForgetSession: Bool {
        switch services.session.phase {
        case .restoring, .account: true
        default: false
        }
    }

    private var watchlists: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeading(title: language.text("Your Watchlist"))
            NavigationLink(value: AppRoute.watchlist(.movie)) {
                AccountMenuRow(key: "Movies Watchlist", symbol: "film")
            }
            .accessibilityIdentifier("movies-watchlist")
            NavigationLink(value: AppRoute.watchlist(.tv)) {
                AccountMenuRow(key: "TV Watchlist", symbol: "tv")
            }
            .accessibilityIdentifier("tv-watchlist")
        }
        .buttonStyle(.plain)
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionHeading(title: language.text("Settings"))
            Button {
                settingsSheet = .language
            } label: {
                AccountMenuRow(key: "Language", symbol: "globe", value: language.nativeName)
            }
            .accessibilityIdentifier("profile-language")
            Button {
                settingsSheet = .appearance
            } label: {
                AccountMenuRow(key: "Appearance", symbol: "circle.lefthalf.filled", value: language.text(appearance.nameKey))
            }
            .accessibilityIdentifier("appearance")
            NavigationLink(value: AppRoute.about) {
                AccountMenuRow(key: "About", symbol: "info.circle")
            }
            .accessibilityIdentifier("about")
        }
        .buttonStyle(.plain)
    }
}
