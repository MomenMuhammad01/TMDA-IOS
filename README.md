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
  <a href="#testing"><img src="showcase/navigation/testing.svg" alt="Testing" width="92"></a>
  <a href="#getting-started"><img src="showcase/navigation/getting-started.svg" alt="Getting Started" width="141"></a>
</p>

## About

TMDA is a native iOS rebuild of my [original Flutter app](https://github.com/Bit-Camp-IO/TMDA-Flutter) for discovering movies and TV shows through TMDB.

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

- Browse and search movies, TV shows, and people; explore cast, reviews, seasons, episodes, and trailers.
- Browse as a guest or sign in to manage your TMDB watchlists.
- English and Arabic (RTL), with Light, Dark, and system appearance.

## Architecture

Feature-first MVVM with repository protocols and dependency injection through [AppServices](TMDA/App/AppServices.swift). Core has no feature dependencies.

<p align="center">
  <img src="showcase/architecture.svg" width="100%" alt="AppServices composes view models, repositories, and the HTTP client. Catalog requests flow through the MVVM layers to TMDB. Core also provides Keychain storage, artwork caching, and pagination.">
</p>

```text
TMDA/
├── App/                 # Composition and navigation
├── Core/                # Infrastructure and app-wide services
├── Features/
│   ├── Shared/           # Common TMDA models and UI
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

### Implementation

- **[Networking](TMDA/Core/Networking/HTTPClient.swift):** Typed requests, injected transports, and separate public and authenticated URLSession configurations. [TMDB configuration](TMDA/Features/Shared/Data/APIConfiguration.swift) stays outside Core.
- **[Artwork](TMDA/Core/Artwork/ArtworkStore.swift):** Actor-based caching, image downsampling, shared downloads, and cancellation when no consumers remain.
- **[Pagination](TMDA/Features/Shared/ViewModels/PagedModel.swift):** Single-flight loading, deduplication, retry, and reuse of loaded pages.
- **[Watchlist](TMDA/Features/Watchlist/ViewModels/WatchlistModel.swift):** Account-scoped membership avoids per-card API requests; opened lists refresh after successful writes.
- **[Sessions](TMDA/Features/Auth/ViewModels/SessionModel.swift):** Keychain-backed account sessions, in-memory guest tokens, and account-scoped state.
- **Native iOS:** [Typed routes and back gestures](TMDA/App/AppRoute.swift), native sheets and dialogs, and [localized layouts](TMDA/Core/Localization/AppLanguage.swift) with selective English fallback for missing Arabic catalog content.

## Testing

[Swift Testing](Tests/Unit) covers repositories, authentication, pagination, cancellation, watchlist consistency, artwork, localization, and Keychain compatibility. Tests do not require a live TMDB account or API token.

Open the TMDA scheme in Xcode and press **⌘U**, or run:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA -showdestinations
xcodebuild -project TMDA.xcodeproj -scheme TMDA \
  -destination 'platform=iOS Simulator,id=YOUR_SIMULATOR_ID' \
  -parallel-testing-enabled NO test
```

## Getting Started

Requires Xcode 27+, an iOS 27+ simulator or device, and a [TMDB API Read Access Token](https://www.themoviedb.org/settings/api).

```sh
git clone https://github.com/MomenMuhammad01/TMDA-IOS.git
cd TMDA-IOS
cp Config/TMDB.example.xcconfig Config/TMDB.xcconfig
```

Set `TMDB_READ_TOKEN` in `Config/TMDB.xcconfig` to your Bearer token (not the v3 API key). This file is gitignored; never commit a real token or distribute a build containing a credential you intend to keep private.

```sh
open TMDA.xcodeproj
```

Select the TMDA scheme and run (⌘R). Configure signing for physical devices. Xcode may need network access to resolve Swift packages on the first build.

## Credits

Developed by [Mo'men Muhammad](https://github.com/MomenMuhammad01). Catalog data and artwork by [TMDB](https://www.themoviedb.org); embedded trailers use [YouTubePlayerKit](https://github.com/SvenTiigi/YouTubePlayerKit).

[MIT License](LICENSE) · [Third-party notices](NOTICE.md)

<p align="center">
  <a href="https://www.themoviedb.org">
    <img src="TMDA/Resources/Assets.xcassets/TMDBLogo.imageset/TMDBLogo.svg" width="100" alt="TMDB">
  </a>
</p>

<p align="center"><sub>This product uses the TMDB API but is not endorsed or certified by TMDB.</sub></p>
