<p align="center">
  <img src="showcase/header.svg" alt="TMDA for iOS — Discover movies and TV shows" width="100%">
</p>

<h1 align="center">TMDA for iOS</h1>

<p align="center">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?style=flat-square&amp;logo=swift&amp;logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-0068D9?style=flat-square">
  <img alt="iOS 27+" src="https://img.shields.io/badge/iOS-27%2B-24292F?style=flat-square&amp;logo=apple&amp;logoColor=white">
  <img alt="MVVM" src="https://img.shields.io/badge/Architecture-MVVM-7656AC?style=flat-square">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/License-MIT-2EA043?style=flat-square"></a>
</p>

<p align="center">
  <a href="#about"><img src="showcase/navigation/about.svg" alt="About" width="83"></a>
  <a href="#showcase"><img src="showcase/navigation/showcase.svg" alt="Showcase" width="105"></a>
  <a href="#features"><img src="showcase/navigation/features.svg" alt="Features" width="100"></a>
  <a href="#architecture"><img src="showcase/navigation/architecture.svg" alt="Architecture" width="121"></a>
  <a href="#engineering-highlights"><img src="showcase/navigation/engineering-highlights.svg" alt="Engineering Highlights" width="185"></a>
  <a href="#tech-stack"><img src="showcase/navigation/tech-stack.svg" alt="Tech Stack" width="114"></a>
  <a href="#testing"><img src="showcase/navigation/testing.svg" alt="Testing" width="92"></a>
  <a href="#getting-started"><img src="showcase/navigation/getting-started.svg" alt="Getting Started" width="141"></a>
</p>

## About

TMDA is a native iOS movie and TV discovery app, rebuilt from my original [Flutter application](https://github.com/Bit-Camp-IO/TMDA-Flutter) using Swift and SwiftUI. It retains the original cinematic visual identity while adopting native navigation, reusable infrastructure, and feature-first MVVM.

Explore the TMDB catalog, discover people, watch trailers, and manage a personal watchlist in English or Arabic, with Light, Dark, and system appearances. TMDA is a discovery app, not a streaming service.

## Showcase

<p align="center">
  <a href="https://www.youtube.com/watch?v=42RaMRsXpRU"><img src="showcase/video-showcase.svg" width="100%" alt="Watch the TMDA for iOS video showcase on YouTube"></a>
</p>

<p align="center">
  <img src="showcase/movies-home.png" width="31%" alt="Movies home in English, Dark appearance">
  <img src="showcase/movie-details.png" width="31%" alt="Movie details for Dune: Part Two, Dark appearance">
  <img src="showcase/search-results.png" width="31%" alt="Movie search results for Dune, Dark appearance">
</p>

<p align="center"><sub>Movies Home &nbsp;·&nbsp; Movie Details &nbsp;·&nbsp; Search Results &nbsp;—&nbsp; Dark / English</sub></p>

<p align="center">
  <img src="showcase/arabic-rtl.png" width="31%" alt="The Simpsons TV details in Arabic with right-to-left layout">
  <img src="showcase/movies-home-light.png" width="31%" alt="Movies home in English, Light appearance">
  <img src="showcase/profile-settings-light.png" width="31%" alt="Guest profile and settings in English, Light appearance">
</p>

<p align="center"><sub>TV Details (Arabic / RTL) &nbsp;·&nbsp; Movies Home (Light) &nbsp;·&nbsp; Profile &amp; Settings (Light)</sub></p>

## Features

| Feature | Description |
| --- | --- |
| Discovery | Dedicated movie and TV home screens, featured carousels, and paginated libraries. |
| Title details | Ratings, genres, cast, reviews, similar titles, recommendations, seasons, and episodes. |
| People | Actor and crew profiles, biographies, and filmographies. |
| Search | Debounced, paginated search across movies, TV shows, and people. |
| Trailers | Embedded YouTube playback without leaving the title detail screen. |
| Accounts and watchlists | Guest browsing, TMDB sign-in, session restoration, and account-synced movie and TV watchlists. |
| Personalization | English and Arabic, right-to-left layouts, locale-aware formatting, and Light, Dark, or system appearance. |

## Architecture

TMDA uses **feature-first MVVM and the Repository Pattern**. SwiftUI views render observable state and forward user actions to view models. View models manage loading, refresh, pagination, and mutations through repository protocols. `AppServices` is the composition root: it supplies concrete repository implementations and creates view models for navigation destinations.

<p align="center">
  <img src="showcase/architecture.svg" width="100%" alt="TMDA architecture: AppServices injects repositories and view models; SwiftUI views communicate with view models, repositories, and the reusable HTTP client to access TMDB. Additional Core services provide artwork caching, Keychain storage, pagination, and localization.">
</p>

The diagram follows a typical catalog request. The other Core services support their own workflows rather than forming steps in every request. `Core` has no feature dependencies. Reusable networking, storage, artwork, and pagination are provider-independent; app-wide localization and appearance remain in Core. TMDB configuration and response mapping live in `Features/Shared` or the feature that owns them.

### Project structure

```text
TMDA/
├── App/
├── Core/
│   ├── Appearance/
│   ├── Artwork/
│   ├── Localization/
│   ├── Navigation/
│   ├── Networking/
│   ├── Pagination/
│   ├── Storage/
│   └── Utilities/
├── Features/
│   ├── Shared/
│   │   ├── Artwork/
│   │   ├── Data/
│   │   ├── ViewModels/
│   │   └── Views/
│   ├── Account/
│   ├── Auth/
│   ├── Movies/
│   ├── People/
│   ├── Reviews/
│   ├── Search/
│   ├── TVShows/
│   └── Watchlist/
└── Resources/
```

| Directory | Responsibility |
| --- | --- |
| [App](TMDA/App) | Entry point, dependency composition, tab navigation, and global presentation. |
| [Core](TMDA/Core) | Reusable infrastructure and cross-cutting application services. |
| [Features](TMDA/Features) | Feature-owned repositories, models, view models, screens, and components. |
| [Features/Shared](TMDA/Features/Shared) | TMDB integration, common media models, shared loading models, and cross-feature UI without a single feature owner. |
| [Resources](TMDA/Resources) | Assets, localized strings, and privacy manifest. |
| [Tests](Tests/Unit) | Unit tests organized by responsibility. |

Feature repositories keep their protocols and implementations together in `Data`. Screens live directly in `Views`, with feature components in `Views/Components`. Shared browsing, detail, and pagination models are reused through feature-specific initializers rather than duplicated across catalog features. Components stay with their natural feature owner even when other features reuse them.

## Engineering Highlights

| Area | Implementation |
| --- | --- |
| Reusable networking | [HTTPClient](TMDA/Core/Networking/HTTPClient.swift) handles typed requests, decoding, cancellation, and injected transports; [APIConfiguration](TMDA/Features/Shared/Data/APIConfiguration.swift) owns TMDB-specific authorization, query parameters, and response validation. Public catalog and private authenticated traffic use separate sessions. |
| Artwork performance | [ArtworkStore](TMDA/Core/Artwork/ArtworkStore.swift) coalesces concurrent requests by URL, downsamples images to their render size, uses bounded decoded-image and HTTP caches, and cancels work when the last consumer leaves. |
| Data loading | [PagedModel](TMDA/Features/Shared/ViewModels/PagedModel.swift) provides single-flight page loading, deduplication, cancellation, and retry. Libraries reuse an already-loaded localized page; the [TMDB response mapper](TMDA/Features/Shared/Data/Models/APIResponses.swift) applies the provider's page limit. |
| Watchlist consistency | [WatchlistModel](TMDA/Features/Watchlist/ViewModels/WatchlistModel.swift) keeps account-scoped membership locally instead of requesting saved status for every card. Explicit writes update membership after success and reload opened libraries to preserve correct pagination. |
| Session security | [KeychainStorage](TMDA/Core/Storage/KeychainStorage.swift) stores data by service and key; the Auth vault owns session-specific identifiers. [SessionModel](TMDA/Features/Auth/ViewModels/SessionModel.swift) restores and validates sessions. Guest tokens stay in memory, and account changes discard private watchlist state. |
| Native interaction | [AppRoute](TMDA/App/AppRoute.swift) provides typed navigation and native back gestures. Preference sheets and confirmation dialogs use native SwiftUI presentation. |
| Localization | [AppLanguage](TMDA/Core/Localization/AppLanguage.swift) coordinates locale and translated UI. Arabic layouts use RTL, with selective English fallback for missing catalog descriptions, biographies, or trailers. |

## Tech Stack

| Area | Technology |
| --- | --- |
| Language and UI | Swift 6, SwiftUI, iOS 27+ (iPhone and iPad targets) |
| Architecture and state | MVVM, Repository Pattern, protocol-based dependency injection, Swift Observation, `@State`, `@Environment` |
| Concurrency | `async/await`, actors, task cancellation |
| Networking | `URLSession`, `URLRequest`, `Codable`, TMDB REST API v3 |
| Storage and artwork | Keychain (Security), UserDefaults, ImageIO, `NSCache`, `URLCache` |
| Localization | String Catalogs (`.xcstrings`), Foundation locale formatting |
| Testing | Swift Testing, injected HTTP transports and session vaults |
| Dependencies | Swift Package Manager; [YouTubePlayerKit](https://github.com/SvenTiigi/YouTubePlayerKit) for embedded video playback |

## Testing

The [unit test target](Tests/Unit) uses Swift Testing and controlled HTTP responses to exercise repository and view-model behavior without a live TMDB account or API token. Session tests use injected vaults, with separate simulator Keychain tests for real storage compatibility. Swift Package Manager may need network access on the first build.

| Coverage | Focus |
| --- | --- |
| [Authentication and sessions](Tests/Unit/Auth) | Request encoding, guest expiry, rejected credentials, rollback, restoration, and invalidation. |
| [Catalog and feature models](Tests/Unit/Catalog) | Request encoding, cache policy, localized fallback, response mapping, and scoped search. |
| [Loading and screen lifecycle](Tests/Unit/Loading) | Page reuse, single-flight loading, deduplication, retry, cancellation, and carousel visibility. |
| [Watchlist](Tests/Unit/Watchlist) | Membership, explicit saves and removals, failed writes, account isolation, and pagination after writes. |
| [Artwork](Tests/Unit/Artwork) | Trusted image paths and last-consumer cancellation. |
| [Networking](Tests/Unit/Networking) | Provider-independent requests and HTTP method forwarding. |
| [Keychain](Tests/Unit/Storage) | Service and key isolation, compatibility with existing sessions, accessibility policy, and deletion. |
| [Localization](Tests/Unit/Localization) | Arabic strings, layout direction, and plural forms. |

### Run the tests

**Xcode:** Open `TMDA.xcodeproj`, select the shared **TMDA** scheme and an iOS simulator, then choose **Product → Test** (⌘U).

**Terminal:** List the available destinations:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA -showdestinations
```

Replace `YOUR_SIMULATOR_ID` with an available iOS simulator ID:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA \
  -destination 'platform=iOS Simulator,id=YOUR_SIMULATOR_ID' \
  -parallel-testing-enabled NO test
```

## Getting Started

### Prerequisites

- Xcode 27 or later with an iOS 27+ simulator or device.
- A TMDB account and your own [API Read Access Token](https://developer.themoviedb.org/docs/getting-started) for live catalog data.

### 1. Clone the repository

```sh
git clone https://github.com/MomenMuhammad01/TMDA-IOS.git
cd TMDA-IOS
```

### 2. Configure TMDB

Open [TMDB API settings](https://www.themoviedb.org/settings/api) and copy your **API Read Access Token** (Bearer token), not the v3 API key.

```sh
cp Config/TMDB.example.xcconfig Config/TMDB.xcconfig
git check-ignore -v Config/TMDB.xcconfig
```

Edit `Config/TMDB.xcconfig` and add the token:

```xcconfig
TMDB_READ_TOKEN = YOUR_TMDB_READ_ACCESS_TOKEN
```

> `Config/TMDB.xcconfig` is excluded by Git. Never commit a real token or distribute a build containing a credential you intend to keep private. The app reads this value from its build configuration.

### 3. Build and run

```sh
open TMDA.xcodeproj
```

Allow Xcode to resolve Swift packages, select the shared **TMDA** scheme and an iOS 27+ simulator, then choose **Product → Run** (⌘R). For a physical device, configure your signing team and bundle identifier under **Signing & Capabilities**.

Browse the catalog as a guest or sign in with a TMDB account to manage your watchlist.

## Credits

Developed by [Mo'men Muhammad](https://github.com/MomenMuhammad01).

<p>
  <a href="https://github.com/Bit-Camp-IO/TMDA-Flutter"><img src="showcase/original-project.svg" width="100%" alt="Original project — TMDA Flutter (view on GitHub)"></a>
</p>

- Catalog data and artwork: [The Movie Database](https://www.themoviedb.org).
- Embedded video playback: [YouTubePlayerKit](https://github.com/SvenTiigi/YouTubePlayerKit) by Sven Tiigi.

The native iOS source code is available under the [MIT License](LICENSE). See [NOTICE.md](NOTICE.md) for third-party attribution.

<p align="center">
  <a href="https://www.themoviedb.org">
    <img src="TMDA/Resources/Assets.xcassets/TMDBLogo.imageset/TMDBLogo.svg" width="100" alt="TMDB">
  </a>
</p>

<p align="center"><sub>This product uses the TMDB API but is not endorsed or certified by TMDB.</sub></p>
