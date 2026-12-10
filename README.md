<p align="center">
  <img src="TMDA/Resources/Assets.xcassets/TMDAMark.imageset/TMDAMark.svg" width="88" alt="TMDA logo">
</p>

<h1 align="center">TMDA for iOS</h1>

<p align="center">
  Discover movies and TV shows, explore the people behind them, and keep track of what you want to watch.
</p>

<p align="center">
  Swift 6 &nbsp;&middot;&nbsp; SwiftUI &nbsp;&middot;&nbsp; iOS 27+
</p>

<p align="center">
  <img src="showcase/movies-home.png" width="23%" alt="Movies home with featured artwork and discovery shelves">
  <img src="showcase/movie-details.png" width="23%" alt="Movie details with cinematic artwork and cast">
  <img src="showcase/search-results.png" width="23%" alt="Movie search results">
  <img src="showcase/arabic-rtl.png" width="23%" alt="Arabic TV show details in a right-to-left layout">
</p>

TMDA for iOS is a native SwiftUI rebuild of my original [Flutter application](https://github.com/MomenMuhammad01/TMDA-Flutter). It preserves the cinematic visual identity of the original while rethinking navigation, state management, networking, and presentation for iOS. The application is written in Swift, with no Flutter runtime or shared Dart code.

## Features

- **Discover:** Explore now-playing, upcoming, popular, and top-rated movies, along with airing and popular TV shows.
- **Explore:** View movie and TV details, cast, biographies, and filmographies, reviews, recommendations, seasons, and episodes.
- **Search:** Find movies, TV shows, and people with category-specific search and paginated results.
- **Trailers:** Watch trailers and teasers inside the app without leaving the current detail screen.
- **Account and watchlist:** Browse as a guest or sign in with a TMDB account to manage a synced movie and TV watchlist.
- **Personalization:** Switch between English and Arabic with right-to-left layout support, and choose Light, Dark, or system appearance.

## Architecture

The project uses a feature-first MVVM architecture with the repository pattern. SwiftUI views render state, observable view models manage workflows, repositories expose data operations, and remote data sources handle provider-specific endpoints and response models. Dependencies are assembled in `AppServices` and injected through protocol-based contracts.

```text
SwiftUI Views
      |
      v
Observable View Models
      |
      v
Repositories (protocols + implementations)
      |
      v
TMDB Remote Data Sources
      |
      v
AppClient / URLSession
```

| Area | Responsibility |
| --- | --- |
| [`App`](TMDA/App) | Dependency composition, session shell, tab navigation, and presentation. |
| [`Features`](TMDA/Features) | Screens, feature components, view models, repositories, and domain data. |
| [`Core`](TMDA/Core) | Typed networking, artwork caching, localization, and reusable loading and pagination. |
| [`Data/TMDB`](TMDA/Data/TMDB) | TMDB-specific authentication headers and request policies. |
| [`SharedUI`](TMDA/SharedUI) | Shared SwiftUI controls, artwork, theme, and presentation components. |
| [`Tests/Unit`](Tests/Unit) | Unit tests for application behavior and data contracts. |

### Engineering decisions

- **State and concurrency:** Swift Observation and `async/await`, with cancellation and stale-response handling for search, pagination, and language changes.
- **Networking:** A typed client built on `URLSession`, with separate cached public requests and ephemeral authenticated requests.
- **Artwork:** Image downsampling, bounded memory caching, and coalescing concurrent requests for the same image and render size.
- **Sessions:** Registered session IDs are stored in Keychain. Guest tokens remain in memory, and passwords are cleared from the sign-in form after submission.
- **Localization:** String Catalogs, locale-aware presentation, right-to-left navigation and layout, localized TMDB requests, and targeted English fallback for unavailable metadata.
- **Dependencies:** Apple's native frameworks handle the application, with [YouTubePlayerKit](https://github.com/SvenTiigi/YouTubePlayerKit) used for embedded trailer playback.

More details: [Architecture](docs/architecture.md) · [Visual design](docs/design.md) · [TMDB integration](docs/tmdb-integration.md)

## Getting started

### Requirements

- Xcode 27 or later with an iOS 27+ simulator or device.
- A [TMDB API Read Access Token](https://developer.themoviedb.org/docs/getting-started).

The project targets iPhone and iPad.

### Setup

1. Clone the repository and enter the project directory.

   ```sh
   git clone https://github.com/MomenMuhammad01/TMDA-IOS.git
   cd TMDA-IOS
   ```

2. Create the local API configuration.

   ```sh
   cp Config/TMDB.example.xcconfig Config/TMDB.xcconfig
   git check-ignore -v Config/TMDB.xcconfig
   ```

   Set `TMDB_READ_TOKEN` in `Config/TMDB.xcconfig` to your TMDB **API Read Access Token**, not the v3 API key. The configuration file is ignored by Git; keep your token private.

3. Open `TMDA.xcodeproj` in Xcode. Allow Swift Package Manager to resolve dependencies, select the shared **TMDA** scheme and a compatible simulator, then run.

   For a physical device, select your Apple signing team and an appropriate bundle identifier in Signing & Capabilities.

A TMDB user account is optional for discovery and search, but is required to manage a personal watchlist.

## Testing

The shared TMDA scheme includes 17 [Swift Testing unit tests](Tests/Unit) covering authentication and session restoration, catalog mapping, localization, pagination, image configuration, networking, and error handling. Test transports and session vaults replace the live services so these tests do not require a TMDB account or API token.

Run the tests in Xcode with **Product > Test**, or from the terminal:

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -parallel-testing-enabled NO test
```

Replace the simulator name with one installed in your Xcode environment. Real-account sign-in and in-app trailer playback were also checked on a physical iPhone during development.

## Credits and license

Built by [Mo'men Muhammad](https://github.com/MomenMuhammad01), creator of the original [TMDA Flutter](https://github.com/MomenMuhammad01/TMDA-Flutter) application.

The native iOS code and original documentation are released under the [MIT License](LICENSE). The Flutter project retains its own Apache 2.0 license. See [NOTICE.md](NOTICE.md) for third-party licenses, artwork rights, and attribution.

This product uses the TMDB API but is not endorsed or certified by TMDB. All movie and TV metadata and artwork are provided by [The Movie Database](https://www.themoviedb.org) and remain subject to their respective rights.
