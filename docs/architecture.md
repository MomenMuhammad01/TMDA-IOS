# Architecture

TMDA uses Swift 6, SwiftUI, feature-scoped models, and repositories. The app targets iPhone and iPad on iOS 27 or later.

| Folder | Responsibility |
| --- | --- |
| [App](../TMDA/App) | Assemble production dependencies, select the session shell, manage tabs and routes, and present account sheets and the trailer dialog. |
| [Features](../TMDA/Features) | Own screens, reusable feature components, workflow models, repositories, and remote data sources. Movies and TV own their respective screen compositions and share catalog behavior. |
| [Core](../TMDA/Core) | Provide HTTPS networking, localization, artwork retrieval and caching, and loading and pagination models. |
| [Data/TMDB](../TMDA/Data/TMDB) | Configure TMDB authorization and provider-specific request rules. |
| [SharedUI](../TMDA/SharedUI) | Provide the visual theme, artwork surfaces, browser presentation, and shared controls. |
| [Tests/Unit](../Tests/Unit) | Cover application logic with Swift Testing. RecordingTransport and TestVault live in the test target. |

## Data and session flow

[AppServices](../TMDA/App/AppServices.swift) builds the service graph. Remote data sources own endpoint paths and response shapes. Repositories map data to app values and apply policies such as English content fallback, cache bypass on refresh, and session rollback. [AppClient](../TMDA/Core/Networking/AppClient.swift) constructs typed HTTPS requests and decodes responses. Foundation's `URLSession` implements [AppTransport](../TMDA/Core/Networking/AppTransport.swift) directly. Catalog traffic uses the HTTP cache. Authenticated traffic uses a separate ephemeral session with cookies, redirects, and caching disabled.

The default preferences store keeps guest entry, language, and appearance choices. Guest tokens live in memory and expire independently of access to the public catalog. Registered sign-in verifies the account profile before the session ID is stored in [Keychain](../TMDA/Features/Auth/Data/DataSources/KeychainSessionVault.swift). The app clears password input after submission. Watchlists use the registered session.

Catalog URLs include the selected API language. Artwork uses a separate download cache and a bounded decoded-image cache. Paging and search models cancel or disregard stale work when the query, filter, or language changes. [TMDB integration](tmdb-integration.md)

## Presentation

`ContentView` owns a navigation stack for each tab. Typed routes carry catalog IDs and season or episode numbers. English and Arabic resources use a String Catalog, and the selected locale drives layout direction, formatting, and API requests. Preference sheets and sign-in preserve the active route.

Movie, TV, and episode trailer controls share a [SwiftUI dialog](../TMDA/Features/Catalog/Views/Components/TrailerPlayer.swift) backed by YouTubePlayerKit. It sits above the current detail screen so navigation and scroll position stay in place. YouTube manages buffering, playback controls, and optional fullscreen. Dismissing the dialog pauses playback and releases the player. An embedded playback error can offer an explicit YouTube link.

## Verification

Run the shared **TMDA** scheme’s Test action for the 17 Swift Testing unit tests. A local TMDB API Read Access Token is needed for live content. Copy `Config/TMDB.example.xcconfig` to the ignored `Config/TMDB.xcconfig` and fill in the token. For a physical device build, choose your Apple signing team in Xcode. The developer manually confirmed real-account sign-in and in-app trailer playback on a physical iPhone.
