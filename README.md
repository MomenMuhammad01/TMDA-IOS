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
  <a href="https://www.youtube.com/watch?v=hMw09a6WymE"><img src="showcase/video-showcase.svg" width="100%" alt="Watch the TMDA for iOS video showcase on YouTube"></a>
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
| Movie and TV discovery | Dedicated home screens with featured titles and now-playing, upcoming, airing, popular and top-rated collections. |
| Title details | Overviews, ratings, genres, cast, reviews, similar titles and recommendations. TV shows include season and episode details. |
| People | Cast and crew profiles, biographies and filmographies across movies and television. |
| Search | Debounced, paginated search for movies, TV shows and people. |
| Trailers | Embedded YouTube playback in a dismissible overlay that preserves the current detail screen. |
| Authentication | Guest browsing, native TMDB sign-in, account restoration and sign-out. |
| Watchlist | Add and remove movies or TV shows from a signed-in TMDB account's watchlist. |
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

TMDA follows **feature-first MVVM with the Repository Pattern**. Features own their screens and workflow state, while protocol-based repositories provide data operations without coupling the UI to TMDB response payloads. Dependencies are composed at the application boundary.

### Project structure

| Module | Responsibility |
| --- | --- |
| [App](TMDA/App) | Dependency composition, session shell, typed navigation routes and app-wide presentation. |
| [Features](TMDA/Features) | Screens, components, view models, feature models, repositories and remote data sources. |
| [Core](TMDA/Core) | Reusable networking, artwork pipeline, pagination, loading state and localization. |
| [Data/TMDB](TMDA/Data/TMDB) | Provider-specific authorization and request/error policies. |
| [SharedUI](TMDA/SharedUI) | Design system, artwork rendering, shared controls and loading views. |
| [Tests](Tests/Unit) | Unit tests grouped by responsibility. |

```text
TMDA/
├── App/
├── Core/
├── Data/
│   └── TMDB/
├── Features/
│   ├── Account/
│   ├── Auth/
│   ├── Catalog/
│   ├── Movies/
│   ├── People/
│   ├── Reviews/
│   ├── Search/
│   ├── TVShows/
│   └── Watchlist/
├── Resources/
└── SharedUI/
```

### Engineering highlights

- **[State and navigation](TMDA/App/ContentView.swift):** Observable models manage session, browsing, search and watchlist workflows. Each tab has its own navigation stack; typed routes identify movies, TV shows, seasons, episodes and people.
- **[Networking](TMDA/Core/Networking/AppClient.swift):** A typed client builds requests and decodes responses, while repositories map remote payloads to application models. Public catalog requests use HTTP caching; authenticated requests use a separate ephemeral session with caching and cookies disabled.
- **[Concurrency](TMDA/Features/Search/ViewModels/SearchModel.swift):** Search uses a 300 ms debounce. Pagination and detail loaders handle cancellation and prevent outdated results from replacing newer state. Failed page loads retain existing items.
- **[Artwork](TMDA/Core/Artwork/ArtworkStore.swift):** An actor-based image store coalesces concurrent requests, downscales images using ImageIO and maintains bounded decoded-image and HTTP caches.
- **[Sessions](TMDA/Features/Auth/ViewModels/SessionModel.swift):** Registered session IDs are stored in Keychain. Guest tokens remain in memory; passwords are cleared after submission. Account restoration validates the current session, and expired sessions clear private watchlist state.
- **[Localization](TMDA/Core/Localization/AppLanguage.swift):** String Catalogs handle UI copy, while the selected locale controls layout direction, formatting and TMDB request language. Missing Arabic overviews, biographies or trailers can fall back to English without replacing available Arabic titles.
- **Dependencies:** The app uses Apple frameworks for its main functionality; YouTubePlayerKit is the external package used for embedded playback.

The repository contracts and injectable transport also make networking and session logic testable without running the live service.

## Testing

<p align="center">
  <img src="showcase/testing.svg" width="100%" alt="17 unit tests across 7 suites: Account 5, Catalog 4, Session 3, Pagination 2, Artwork 1, Localization 1, Networking 1">
</p>

The [unit test target](Tests/Unit) uses Swift Testing with injected transports and in-memory session vaults. Tests run against controlled responses rather than live TMDB services, so no API token or TMDB account is required for the test suite. Swift Package Manager may need network access to resolve dependencies on the first build.

### What's tested

| Suite | Tests | Focus |
| --- | ---: | --- |
| [Account repository](Tests/Unit/Account/AccountRepositoryTests.swift) | 5 | Sign-in requests, rejected credentials, session rollback, guest expiry and API errors. |
| [Catalog repository](Tests/Unit/Catalog/CatalogRepositoryTests.swift) | 4 | Response mapping, request encoding, refresh cache policy and Arabic content fallback. |
| [Session model](Tests/Unit/Auth/SessionModelTests.swift) | 3 | Guest access, invalid session restoration and clearing watchlist state. |
| [Pagination](Tests/Unit/Loading/PagedModelTests.swift) | 2 | Failed-page retry, deduplication and discarding late responses. |
| [Artwork](Tests/Unit/Artwork/ImageConfigurationTests.swift) | 1 | Trusted artwork host and path validation. |
| [Localization](Tests/Unit/Localization/LocalizationTests.swift) | 1 | Arabic strings, layout direction and plural forms. |
| [Networking](Tests/Unit/Networking/AppClientTests.swift) | 1 | Reusable client requests without TMDB authorization. |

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
