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
  <a href="#tech-stack"><img src="showcase/navigation/tech-stack.svg" alt="Tech Stack" width="114"></a>
  <a href="#architecture"><img src="showcase/navigation/architecture.svg" alt="Architecture" width="121"></a>
  <a href="#testing"><img src="showcase/navigation/testing.svg" alt="Testing" width="92"></a>
  <a href="#getting-started"><img src="showcase/navigation/getting-started.svg" alt="Getting Started" width="141"></a>
</p>

## About

TMDA is a native iOS app for discovering movies and TV shows. Explore the TMDB catalog, browse cast and crew, watch trailers, and keep a personal watchlist. The app supports English and Arabic, right-to-left layouts, and light and dark appearances.

The iOS edition is a complete native rebuild of my original Flutter application, retaining its cinematic visual identity while adopting native navigation, Swift Concurrency, and a feature-first MVVM architecture with the Repository Pattern.

<p>
  <a href="https://github.com/Bit-Camp-IO/TMDA-Flutter"><img src="showcase/original-project.svg" width="100%" alt="Original project — TMDA Flutter (view on GitHub)"></a>
</p>

## Showcase

<p align="center">
  <a href="https://www.youtube.com/watch?v=42RaMRsXpRU"><img src="showcase/video-showcase.svg" width="100%" alt="Watch the TMDA for iOS video showcase on YouTube"></a>
</p>

<p align="center">
  <img src="showcase/movies-home.png" width="23%" alt="Movies home">
  <img src="showcase/movie-details.png" width="23%" alt="Movie details">
  <img src="showcase/search-results.png" width="23%" alt="Search results">
  <img src="showcase/arabic-rtl.png" width="23%" alt="Arabic TV details in right-to-left layout">
</p>

<p align="center"><sub>Movies &nbsp;·&nbsp; Movie Details &nbsp;·&nbsp; Search &nbsp;·&nbsp; Arabic / RTL</sub></p>

## Features

<p align="center">
  <img src="showcase/features.svg" width="100%" alt="Discover, explore, save and localize">
</p>

| Feature | Description |
| --- | --- |
| Movie and TV discovery | Dedicated movie and TV home screens with auto-playing featured carousels and paginated libraries. |
| Title details | Overviews, ratings, genres, cast, reviews, similar titles and recommendations. TV shows include season and episode details. |
| People | Cast and crew profiles, biographies and filmographies across movies and television. |
| Search | Debounced search for movies, TV shows and people, with automatic pagination. |
| Trailers | Embedded YouTube playback in a dismissible overlay that preserves the current detail screen. |
| Authentication | Guest browsing, native TMDB sign-in, account restoration and sign-out. |
| Watchlist | Save movies or TV shows to a TMDB account and browse lists that load more as you scroll. |
| Localization and appearance | English and Arabic, full right-to-left layout, locale-aware formatting, and Light, Dark or system appearance. |

TMDA is a discovery and watchlist app, not a movie or TV streaming service.

## Tech Stack

| Area | Technology |
| --- | --- |
| Language | Swift 6 |
| UI | SwiftUI |
| Platform | iOS 27+, iPhone and iPad targets |
| Architecture | Feature-first MVVM, Repository Pattern, SOLID principles |
| State management | Swift Observation (`@Observable`), `@State`, `@Environment` |
| Concurrency | Swift Concurrency, `async/await`, actors, task cancellation |
| Dependency injection | Protocol-based repositories and transports, composition in `AppServices` |
| Networking | Foundation, `URLSession`, `URLRequest`, `Codable` |
| API | TMDB API v3 (REST) |
| Image pipeline | ImageIO, `NSCache`, `URLCache` |
| Session storage | Keychain (Security framework), `UserDefaults` for preferences |
| Localization | String Catalogs (`.xcstrings`), Foundation locale formatting |
| Video playback | [YouTubePlayerKit](https://github.com/SvenTiigi/YouTubePlayerKit) |
| Testing | Swift Testing, injected test transports and session vaults |
| Dependencies | Swift Package Manager |

## Architecture

TMDA follows **feature-first MVVM with the Repository Pattern**. SwiftUI views render model state and send user actions to view models. View models own loading, refresh, pagination and mutations. They receive repository protocols through `AppServices`, which selects the TMDB implementations at launch and constructs models for each navigation destination.

Movies, TV Shows, People and Reviews configure shared browse, detail and localized list models with their own repository operations. Search owns query debouncing and result scope. The session model owns authentication, guest access and account profile refresh. A separate Watchlist model reads the active account from the session and owns saved-title membership and library data. Views own navigation, formatting, input focus, playback presentation and appearance. Static screens and presentational components use ordinary view state.

### Project structure

| Module | Responsibility |
| --- | --- |
| [App](TMDA/App) | Dependency composition, session shell, typed navigation routes and app-wide presentation. |
| [Core](TMDA/Core) | HTTP, Keychain storage, artwork caching, pagination values, localization, appearance and browser presentation. |
| [Features](TMDA/Features) | Feature-owned screens, components, view models, models and repositories. |
| [Features/Shared](TMDA/Features/Shared) | TMDB integration, shared media models, artwork configuration, loading view models and cross-feature UI. |
| [Resources](TMDA/Resources) | Assets, localized strings and the privacy manifest. |
| [Tests](Tests/Unit) | Unit tests grouped by responsibility. |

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

Features place screens directly in `Views`, reusable feature components in `Views/Components`, and feature models in `Data/Models`. Repository protocols sit beside their implementations in `Data`. `ViewModels` and `Data/DataSources` are used where the feature needs them.

`Core` has no feature dependencies. `Features/Shared` holds TMDA-specific code without a single feature owner. Features can reuse components from their natural owners, such as the Watchlist button, People cast models, and Reviews preview.

### Engineering highlights

- **[State and navigation](TMDA/App/ContentView.swift):** Observable models manage session, browsing, search and watchlist workflows. Each tab has its own navigation stack; typed routes identify movies, TV shows, seasons, episodes and people.
- **Networking.** `HTTPClient` builds typed requests, selects an injected transport and decodes responses. `APIConfiguration` supplies the TMDB host, authorization, session query and response validation. Catalog requests can use HTTP caching. Authenticated requests use an ephemeral session with caching and cookies disabled. [HTTP client](TMDA/Core/Networking/HTTPClient.swift) · [API configuration](TMDA/Features/Shared/Data/APIConfiguration.swift)
- **Pagination.** Libraries reuse the localized page already on the parent screen. Libraries, search, reviews and watchlists request another page at about 80% of the available scroll distance. Failed page loads retain items for retry. The TMDB response mapper applies its 500-page limit and preserves the reported total. [Paging model](TMDA/Features/Shared/ViewModels/PagedModel.swift) · [Response mapping](TMDA/Features/Shared/Data/Models/APIResponses.swift)
- **[Artwork](TMDA/Core/Artwork/ArtworkStore.swift)** shares downloads by URL, downsamples at the requested render size, and cancels work when its last consumer leaves. Decoded images and HTTP responses use bounded caches.
- **Watchlist.** Cards look up saved status in a local dictionary scoped to the account. A bounded background read warms recent saves, and library pages add the titles they display. An individual detail screen can check an unknown title. Explicit saves and removals update the dictionary after success and reload an opened list from page one so pagination uses the new row order. [Watchlist model](TMDA/Features/Watchlist/ViewModels/WatchlistModel.swift)
- **Sessions.** Auth owns session identifiers and their Keychain key. `KeychainStorage` reads, writes and deletes data by service and key. Guest tokens remain in memory and passwords are cleared after submission. Account restoration validates the current session. The Watchlist discards private state when the active account changes. [Session model](TMDA/Features/Auth/ViewModels/SessionModel.swift) · [Keychain storage](TMDA/Core/Storage/KeychainStorage.swift)
- **[Localization](TMDA/Core/Localization/AppLanguage.swift):** String Catalogs handle UI copy, while the selected locale controls layout direction, formatting and TMDB request language. Missing Arabic overviews, biographies or trailers can fall back to English without replacing available Arabic titles.
- **Dependencies:** The app uses Apple frameworks for its main functionality; YouTubePlayerKit is the external package used for embedded playback.

Tests exercise repository and view model behavior through controlled responses from an injected HTTP transport and session vault.

## Testing

<p align="center">
  <img src="showcase/testing.svg" width="100%" alt="39 unit tests across 12 suites covering authentication, Keychain storage, catalog data, feature models, session state, pagination, watchlist, screen lifecycle, artwork, localization and networking">
</p>

The [unit test target](Tests/Unit) uses Swift Testing with injected transports and in-memory session vaults. Tests run against controlled responses rather than live TMDB services, so no API token or TMDB account is required for the test suite. Swift Package Manager may need network access to resolve dependencies on the first build.

### What's tested

| Suite | Tests | Focus |
| --- | ---: | --- |
| [Authentication](Tests/Unit/Auth/AuthRepositoryTests.swift) | 5 | Request encoding, guest expiry, rejected credentials and rollback. |
| [Catalog data](Tests/Unit/Catalog/CatalogRepositoryTests.swift) | 6 | Search encoding, cache policy, Arabic fallback, TV detail mapping and TMDB’s page limit. |
| [Feature models](Tests/Unit/Catalog/FeatureModelTests.swift) | 2 | Localized library page reuse and refresh, scoped search and pagination. |
| [Session model](Tests/Unit/Auth/SessionModelTests.swift) | 3 | Guest access, session restoration and invalidation. |
| [Pagination](Tests/Unit/Loading/PagedModelTests.swift) | 7 | Page reuse, threshold, single-flight, cancellation, deduplication and retry. |
| [Watchlist](Tests/Unit/Watchlist/WatchlistModelTests.swift) | 6 | Local indicators, explicit saves and removals, failed writes, account isolation, refresh and pagination after writes. |
| [Screen lifecycle](Tests/Unit/Loading/ScreenLifecycleTests.swift) | 3 | Interrupted detail and shelf loads, carousel advancement and visibility. |
| [Artwork](Tests/Unit/Artwork) | 2 | Trusted image paths and last-consumer cancellation. |
| [Localization](Tests/Unit/Localization/LocalizationTests.swift) | 1 | Arabic strings, layout direction and plural forms. |
| [Networking](Tests/Unit/Networking/HTTPClientTests.swift) | 2 | Provider-independent requests and HTTP method forwarding. |
| [Keychain storage](Tests/Unit/Storage/KeychainStorageTests.swift) | 2 | Service and key isolation, legacy session compatibility, accessibility and deletion. |

### Run the tests

**Xcode:** Open `TMDA.xcodeproj`, select the shared **TMDA** scheme and an iOS simulator, then choose **Product → Test** (⌘U).

**Terminal:** List the available destinations first:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA -showdestinations
```

Copy the ID of an available iOS simulator into the following command:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA \
  -destination 'platform=iOS Simulator,id=YOUR_SIMULATOR_ID' \
  -parallel-testing-enabled NO test
```

## Getting Started

<p align="center">
  <img src="showcase/setup.svg" width="100%" alt="Clone the source, configure your TMDB token, and run in Xcode">
</p>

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

Create the local configuration from the included template:

```sh
cp Config/TMDB.example.xcconfig Config/TMDB.xcconfig
git check-ignore -v Config/TMDB.xcconfig
```

Edit `Config/TMDB.xcconfig` and replace the placeholder with your token:

```xcconfig
TMDB_READ_TOKEN = YOUR_TMDB_READ_ACCESS_TOKEN
```

> `Config/TMDB.xcconfig` is excluded by Git. Never commit a real token or distribute a build containing a credential you intend to keep private. The app reads this value from its build configuration.

### 3. Build and run

```sh
open TMDA.xcodeproj
```

Allow Xcode to resolve Swift packages, select the shared **TMDA** scheme and an iOS 27+ simulator, then choose **Product → Run** (⌘R).

For a physical device, set your signing team and an appropriate bundle identifier under **Signing & Capabilities**.

You can browse the catalog as a guest. Sign in with a TMDB user account to manage your personal watchlist.

## Credits

Developed by [Mo'men Muhammad](https://github.com/MomenMuhammad01).

- Original application: [TMDA Flutter](https://github.com/Bit-Camp-IO/TMDA-Flutter).
- Catalog data and artwork: [The Movie Database](https://www.themoviedb.org).
- Embedded video playback: [YouTubePlayerKit](https://github.com/SvenTiigi/YouTubePlayerKit) by Sven Tiigi.

The native iOS source code is available under the [MIT License](LICENSE). See [NOTICE.md](NOTICE.md) for third-party attribution.

<p align="center">
  <a href="https://www.themoviedb.org">
    <img src="TMDA/Resources/Assets.xcassets/TMDBLogo.imageset/TMDBLogo.svg" width="100" alt="TMDB">
  </a>
</p>

<p align="center"><sub>This product uses the TMDB API but is not endorsed or certified by TMDB.</sub></p>
