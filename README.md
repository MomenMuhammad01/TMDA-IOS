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

## About

TMDA is a native iOS app for discovering movies and TV shows. Explore the TMDB catalog, browse cast and crew, watch trailers, and keep a personal watchlist. The app supports English and Arabic, right-to-left layouts, and light and dark appearances.

I originally built [TMDA in Flutter](https://github.com/Bit-Camp-IO/TMDA-Flutter). The iOS edition is a complete rebuild in Swift and SwiftUI, retaining the original cinematic visual identity while adopting native navigation, Swift Concurrency, and a feature-first MVVM architecture with the Repository Pattern.

<p align="center">
  <a href="#about">About</a> &nbsp;·&nbsp;
  <a href="#showcase">Showcase</a> &nbsp;·&nbsp;
  <a href="#features">Features</a> &nbsp;·&nbsp;
  <a href="#tech-stack">Tech Stack</a> &nbsp;·&nbsp;
  <a href="#architecture">Architecture</a> &nbsp;·&nbsp;
  <a href="#getting-started">Getting Started</a>
</p>

## Showcase

<p align="center">
  <img src="showcase/movies-home.png" width="23%" alt="Movies home">
  <img src="showcase/movie-details.png" width="23%" alt="Movie details">
  <img src="showcase/search-results.png" width="23%" alt="Search results">
  <img src="showcase/arabic-rtl.png" width="23%" alt="Arabic TV details in right-to-left layout">
</p>

<p align="center"><sub>Movies &nbsp;·&nbsp; Movie Details &nbsp;·&nbsp; Search &nbsp;·&nbsp; Arabic / RTL</sub></p>

## Features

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

### State, networking and performance

- **State and navigation:** Observable models manage session, browsing, search and watchlist workflows. Each tab has its own navigation stack; typed routes identify movies, TV shows, seasons, episodes and people.
- **Networking:** A typed client builds requests and decodes responses, while repositories map remote payloads to application models. Public catalog requests use HTTP caching; authenticated requests use a separate ephemeral session with caching and cookies disabled.
- **Concurrency:** Search uses a 300 ms debounce. Pagination and detail loaders handle cancellation and prevent outdated results from replacing newer state. Failed page loads retain existing items.
- **Artwork:** An actor-based image store coalesces concurrent requests, downscales images using ImageIO and maintains bounded decoded-image and HTTP caches.
- **Sessions:** Registered session IDs are stored in Keychain. Guest tokens remain in memory; passwords are cleared after submission. Account restoration validates the current session, and expired sessions clear private watchlist state.
- **Localization:** String Catalogs handle UI copy, while the selected locale controls layout direction, formatting and TMDB request language. Missing Arabic overviews, biographies or trailers can fall back to English without replacing available Arabic titles.
- **Dependencies:** The app uses Apple frameworks for its main functionality; YouTubePlayerKit is the external package used for embedded playback.

The repository contracts and injectable transport also make networking and session logic testable without running the live service.

## Testing

The project includes **17 Swift Testing unit tests** covering request encoding, authentication and session restoration, watchlist state, catalog mapping, localization, pagination, image configuration and error handling.

The tests use recorded responses and in-memory session storage. They do not require a real TMDB account or token.

Run the shared **TMDA** scheme's Test action in Xcode, or use:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -parallel-testing-enabled NO test
```

Replace the simulator name with an installed iOS 27+ simulator.

## Getting Started

**Requirements:** Xcode 27 or later and a [TMDB API Read Access Token](https://developer.themoviedb.org/docs/getting-started).

1. Clone the project.

   ```sh
   git clone https://github.com/MomenMuhammad01/TMDA-IOS.git
   cd TMDA-IOS
   ```

2. Create your local configuration.

   ```sh
   cp Config/TMDB.example.xcconfig Config/TMDB.xcconfig
   git check-ignore -v Config/TMDB.xcconfig
   ```

3. Set `TMDB_READ_TOKEN` in `Config/TMDB.xcconfig` to your TMDB **API Read Access Token**, not the v3 API key. This configuration is ignored by Git.

4. Open `TMDA.xcodeproj`, resolve Swift packages, select the **TMDA** scheme and run on a compatible simulator. For a physical device, configure your signing team and bundle identifier.

A TMDB account is optional for discovery and search, but required for a personal watchlist.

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
