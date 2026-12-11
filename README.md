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
  <a href="#tech-stack"><img src="showcase/navigation/tech-stack.svg" alt="Tech Stack" width="114"></a>
  <a href="#getting-started"><img src="showcase/navigation/getting-started.svg" alt="Getting Started" width="141"></a>
</p>

## About

TMDA is a native iOS app for discovering movies and TV shows, rebuilt from my [original Flutter application](https://github.com/Bit-Camp-IO/TMDA-Flutter) using Swift and SwiftUI. The iOS version retains the original cinematic design while adopting native navigation and platform APIs.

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

- **Movies & TV shows:** Featured carousels, upcoming releases, popular titles, and paginated catalog browsing.
- **Title details:** Ratings, genres, cast, reviews, recommendations, similar titles, seasons, and episodes.
- **People:** Actor and crew profiles, biographies, and filmographies.
- **Search:** Search movies, TV shows, and people with debounced queries and pagination.
- **Trailers:** Watch embedded YouTube trailers without leaving the detail screen.
- **Account & watchlist:** Guest access, TMDB sign-in, session restoration, and personal movie and TV watchlists.
- **Personalization:** English and Arabic with RTL support, plus Light, Dark, and system appearance.

## Architecture

Feature-first MVVM with the Repository Pattern. Views render observable state and forward user actions to view models, which handle loading and mutations through repository protocols. [AppServices](TMDA/App/AppServices.swift) composes dependencies and creates the view models.

<p align="center">
  <img src="showcase/architecture.svg" width="100%" alt="AppServices composes view models, repositories, and the HTTP client. Catalog requests flow through the MVVM layers to TMDB. Core also provides Keychain storage, artwork caching, and pagination.">
</p>

### Project Structure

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

Each feature owns its repositories, models, view models, and views. Application-specific common components live in `Features/Shared`, while `Core` contains reusable infrastructure and app-wide services without depending on features.

### Engineering Highlights

- **Networking:** [HTTPClient](TMDA/Core/Networking/HTTPClient.swift) uses typed requests and injected transports. [APIConfiguration](TMDA/Features/Shared/Data/APIConfiguration.swift) handles TMDB-specific authentication and validation. Authenticated traffic uses a separate ephemeral session.
- **Artwork:** [ArtworkStore](TMDA/Core/Artwork/ArtworkStore.swift) coalesces downloads, downsamples images to their render size, maintains bounded caches, and cancels work when the last consumer leaves.
- **Pagination:** [PagedModel](TMDA/Features/Shared/ViewModels/PagedModel.swift) prevents overlapping loads, deduplicates results, and supports cancellation and retry. Libraries reuse their initial page instead of fetching it again.
- **Watchlist:** [WatchlistModel](TMDA/Features/Watchlist/ViewModels/WatchlistModel.swift) maintains account-scoped membership to avoid per-card API requests, updating local state after successful writes.
- **Sessions:** [KeychainStorage](TMDA/Core/Storage/KeychainStorage.swift) provides reusable secure storage. [SessionModel](TMDA/Features/Auth/ViewModels/SessionModel.swift) restores account sessions and keeps guest tokens in memory.
- **Native interaction:** [AppRoute](TMDA/App/AppRoute.swift) supports typed navigation and interactive back gestures. Preferences use native sheets and confirmation dialogs, with locale-aware presentation.

## Tech Stack

| Area | Technology |
| --- | --- |
| Language & UI | Swift 6, SwiftUI |
| Platform | iOS 27+, iPhone and iPad targets |
| Architecture | MVVM, Repository Pattern, protocol-based dependency injection |
| State & concurrency | Swift Observation, `async/await`, actors |
| Networking | URLSession, Codable, TMDB REST API v3 |
| Storage & images | Keychain, UserDefaults, ImageIO, NSCache, URLCache |
| Localization | String Catalogs, Foundation locale formatting |
| Dependencies | Swift Package Manager, YouTubePlayerKit |

## Getting Started

### Prerequisites

- Xcode 27 or later.
- An iOS 27+ simulator or device.
- A [TMDB API Read Access Token](https://www.themoviedb.org/settings/api).

### 1. Clone

```sh
git clone https://github.com/MomenMuhammad01/TMDA-IOS.git
cd TMDA-IOS
```

### 2. Configure TMDB

```sh
cp Config/TMDB.example.xcconfig Config/TMDB.xcconfig
```

Add your API Read Access Token (Bearer token, not the v3 API key) to `Config/TMDB.xcconfig`:

```xcconfig
TMDB_READ_TOKEN = YOUR_TMDB_READ_ACCESS_TOKEN
```

The local configuration is excluded from Git. Never commit a real token or distribute a build containing a credential you intend to keep private.

### 3. Run

```sh
open TMDA.xcodeproj
```

Select the **TMDA** scheme and an iOS simulator, then run with **⌘R**. Xcode resolves the package dependency on the first build. For a physical device, configure your signing team and bundle identifier.

## Credits

Designed and developed by [Mo'men Muhammad](https://github.com/MomenMuhammad01).

Interested in contributing or collaborating? Contact me at [momenmuhammad01@gmail.com](mailto:momenmuhammad01@gmail.com).

## License

[MIT License](LICENSE) · [Third-party notices](NOTICE.md)

<p align="center">
  <a href="https://www.themoviedb.org">
    <img src="TMDA/Resources/Assets.xcassets/TMDBLogo.imageset/TMDBLogo.svg" width="100" alt="TMDB">
  </a>
</p>

<p align="center"><sub>This product uses the TMDB API but is not endorsed or certified by TMDB.</sub></p>
