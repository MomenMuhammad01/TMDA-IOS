# TMDB v3 integration

TMDA sends HTTPS requests to `https://api.themoviedb.org/3`. The API Read Access Token authenticates the app using `Authorization: Bearer …`. Catalog reads do not require a TMDB user or guest ID. Account operations also carry a registered user’s `session_id`. [TMDB app authentication](https://developer.themoviedb.org/docs/authentication-application), [v3 OpenAPI](https://developer.themoviedb.org/openapi).

## Implemented endpoints

Paths in this table are relative to `/3`. Public fields include `language` when supported. Paged calls send `page` and read `page`, `results` and `total_pages`.

| Method and path | Purpose and contract |
| --- | --- |
| GET `/configuration` | Get HTTPS image CDN and supported poster, backdrop, profile and still sizes. |
| GET `/movie/{now_playing,upcoming,popular,top_rated}` | Movie browse shelves and paged lists. |
| GET `/tv/{airing_today,on_the_air,popular,top_rated}` | TV browse shelves and paged lists. `on_the_air` is TMDB’s rolling on-the-air window. |
| GET `/search/{movie,tv,person}` | Category-specific text search with `query` and `include_adult=false`. |
| GET `/{movie,tv}/{id}` | Details plus `append_to_response=credits,videos,reviews,recommendations,similar`. Arabic overview and trailer gaps can use a focused English details request. |
| GET `/{movie,tv}/{id}/{similar,recommendations,reviews}` | Paged collections after a title preview. Reviews are user-authored in the language TMDB returns. |
| GET `/person/{id}` | Person details with `append_to_response=combined_credits`. Split mixed media by the response’s `media_type`, combine acting and crew credits and deduplicate. Arabic biography can fall back to English. |
| GET `/tv/{id}/season/{number}` | Season metadata and episode list. Specials can use season number 0. |
| GET `/tv/{id}/season/{number}/episode/{episode}` | Episode metadata and appended `videos`. Arabic overview or trailer can use English fallback. |
| GET `/authentication/guest_session/new` | Start a guest API session. Read its ID and UTC expiration. The app holds the guest ID in memory and does not use it for identity or watchlists. |
| GET `/authentication/token/new` | Obtain a short-lived request token. |
| POST `/authentication/token/validate_with_login` | JSON `username`, `password`, `request_token`. Validate the token with native credentials. |
| POST `/authentication/session/new` | JSON `request_token` from validation. Returns a `session_id`. |
| GET `/account?session_id=…` | Bootstrap the authenticated account’s numeric ID and profile. The current reference lists `/account/{account_id}`; resolving the account from the user session uses the v3 current-account route. |
| GET `/account/{id}/watchlist/{movies,tv}` | Read movie and TV watchlists authenticated by `session_id`, sorted newest first. |
| GET `/{movie,tv}/{id}/account_states` | Read `watchlist` membership for the current title and signed-in account. |
| POST `/account/{id}/watchlist` | JSON `media_type`, `media_id`, `watchlist`. Use `true` to add and `false` to remove. A user session is required. |
| DELETE `/authentication/session` | Revoke the user session using a JSON `session_id` body. |

TMDB documents guest permissions inconsistently. The guest-session creation reference mentions lists, while its authentication guide describes ratings. The account watchlist contracts take a registered user session and numeric account ID. TMDA uses no guest writes and offers sign-in when the user requests a watchlist. [Guest session endpoint](https://developer.themoviedb.org/reference/authentication-create-guest-session), [guest authentication guide](https://developer.themoviedb.org/docs/authentication-guest-sessions), [Watchlist endpoint](https://developer.themoviedb.org/reference/account-add-to-watchlist).

## Localization and artwork

`en-US` and `ar-SA` select the metadata language. No selected language becomes a `region` filter. TMDB can return original titles or untranslated names and roles. TMDA preserves these strings and uses the original title when a translated title is blank. If localized overview, biography, or trailers are missing from details, specific English calls can supply those fields. Season or episode lists display localized placeholders for unavailable fields. Review text is shown as returned by TMDB.

TMDB selects poster language with original-language fallback. Backdrops and stills usually have no language. The app uses the primary artwork paths from each localized response. For a future explicit `/images` gallery, follow TMDB’s `include_image_language` rules for the desired language codes plus `null`. [TMDB languages](https://developer.themoviedb.org/docs/languages), [image languages](https://developer.themoviedb.org/docs/image-languages), [image URLs](https://developer.themoviedb.org/docs/image-basics).

## Integration changes

Native sign-in uses JSON bodies and sends user credentials to the official HTTPS host only. Registration, password recovery, profile editing, and attribution open official TMDB pages in the system Safari browser view presented inside TMDA. Safari owns web page content and form data. Account ownership comes from the user session, and watchlist membership on account pages comes from the list response. Discovery and search pages can request an add directly, and details fetch individual membership when needed. The app avoids the historical per-row status request pattern. Appending public detail resources keeps most detail loads to one request without caching account-specific data. [Native login endpoint](https://developer.themoviedb.org/reference/authentication-create-session-from-login), [session creation](https://developer.themoviedb.org/reference/authentication-create-session), [append to response](https://developer.themoviedb.org/docs/append-to-response), [Safari view controller](https://developer.apple.com/documentation/safariservices/sfsafariviewcontroller).

The client handles offline conditions, malformed data, HTTP and TMDB error codes, rate limiting, denied sessions and cancellation. A user-visible retry recovers transient reads. Watchlist writes and login operations avoid automatic retries. Selected trailers and teasers play in an embedded YouTubePlayerKit dialog. The dialog offers an explicit external link if embedded playback reports an error. About displays TMDB’s approved mark and required acknowledgement. Review TMDB’s terms before commercial use. [Errors](https://developer.themoviedb.org/docs/errors), [rate limiting](https://developer.themoviedb.org/docs/rate-limiting), [usage and attribution](https://developer.themoviedb.org/docs/faq).
