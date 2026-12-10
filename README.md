# TMDA for iOS

TMDA is a SwiftUI app for discovering movies and TV, exploring the people behind them, and keeping a TMDB watchlist. Browse as a guest or sign in with a TMDB account. English and Arabic are available in the app.

## Run locally

1. Open `TMDA.xcodeproj` in Xcode 27 or newer with an iOS 27 simulator. The app targets iPhone and iPad on iOS 27 and later.
2. Before adding a credential, add `/Config/TMDB.xcconfig` to your clone’s `.git/info/exclude` and verify it with `git check-ignore -v Config/TMDB.xcconfig`.
3. Copy `Config/TMDB.example.xcconfig` to `Config/TMDB.xcconfig`. Set `TMDB_READ_TOKEN` to the **API Read Access Token** from TMDB Account Settings → API. Keep this file and your TMDB password private.
4. Select the shared **TMDA** scheme and run. For a physical device, set your signing team and bundle identifier in Xcode.

TMDB’s website handles account creation, password recovery, and profile edits. The [TMDB setup guide](https://developer.themoviedb.org/docs/getting-started) explains how to obtain an API credential.

## Source layout

- [Features](TMDA/Features) groups screens, components, workflow state, and feature-owned data by responsibility. Shared repositories expose capability contracts. The TMDB data sources group endpoint methods with the client and request policy they use.
- [Movies](TMDA/Features/Movies) and [TV Shows](TMDA/Features/TVShows) each own their home and details screens. Start in their own screen to change shelf order, detail sections, or cover geometry. [Catalog](TMDA/Features/Catalog) supplies reusable shelves, poster cards, detail components, and catalog data operations.
- [App](TMDA/App) starts SwiftUI, assembles dependencies, and owns app-wide navigation and presentation.
- [Core](TMDA/Core) holds networking, artwork fetching and caching, localization, and reusable loading state.
- [Service adapters](TMDA/Data/TMDB) configure reusable networking for TMDB, including session queries and API-specific error rules.
- [SharedUI](TMDA/SharedUI) holds cross-feature SwiftUI views and styles, including artwork rendering, loading controls, and the theme.

## Verify

Run the **TMDA** scheme’s Test action in Xcode. [Swift Testing unit suites](Tests/Unit) and [XCUITest journeys](Tests/UI) are grouped by responsibility and use fixture responses.

```sh
xcodebuild -project TMDA.xcodeproj -scheme TMDA \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -parallel-testing-enabled NO test
```

Run the **TMDA Live API** scheme explicitly to check [the live TMDB integration](Tests/Integration) using the locally configured app token. To include one invented-login rejection check, enable `TMDB_PROBE_LOGIN` in that scheme’s Test environment or prefix its `xcodebuild` invocation with `TEST_RUNNER_TMDB_PROBE_LOGIN=1`.

To inspect deterministic content manually, add `--fixtures` to the Debug scheme’s launch arguments. The fixture account uses username `sam` and password `screening`. To start over, add `--reset-fixtures` for one launch. Fixture mode is compiled out of Release builds.

The working copy also contains local learning and maintenance notes, starting at `docs/swiftui-learning-guide.md`. The developer keeps that folder in Git’s local exclude list.
