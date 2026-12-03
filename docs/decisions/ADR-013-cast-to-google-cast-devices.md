# ADR-013 — Cast to Google Cast devices from a local server

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-12-03 |
| Related | FEAT-004 WI-062, WI-063; amends ADR-006 and ADR-008 |
| Approved by user | Yes (2026-12-03, owner: "Accept all the ADR from 11 to 14, where I have updated 14 with macos only.") |

## Context

`B-S37-OutputDevice` draws cast targets; ADR-008 hid them. The music lives on the phone, so a Cast receiver must fetch it from the phone over the local network. Checked 2026-12-03: `flutter_chrome_cast` (1.4.x) wraps the Google Cast SDK on Android and iOS only; the Default Media Receiver (app id `CC1AD845`) plays common audio formats without a custom receiver app. Release builds have no internet permission today (WI-053), and local sockets need it on Android.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| Google Cast with `flutter_chrome_cast`, Default Media Receiver, files served by a small HTTP server on the phone | Works with Chromecast, Nest and Cast speakers; no cloud; no custom receiver to host | Needs INTERNET permission and a local server; Google Play services required |
| DLNA/UPnP | No Google dependency | Patchy device support; larger work |
| Custom receiver app | Full control of the TV screen | Must be hosted on the web and registered; adds a cloud piece |

## Decision

Use Google Cast through `flutter_chrome_cast` with the Default Media Receiver. While a session is active, a small Kotlin HTTP server on the phone streams the queued files and artwork with Range support, bound to the Wi-Fi address, each URL carrying a random per-session token; it stops when casting stops. The app adds `INTERNET`, `ACCESS_NETWORK_STATE` and `ACCESS_WIFI_STATE` (plus whatever current Android versions require for local-network access) and says so in the README. Android only; Studio only (S-37 is a Studio screen).

## Consequences

- The app's promise changes from "no network" to "local network only, while casting"; no data goes to the internet from the app.
- The audio handler gains a remote mode (hand-over both ways); notification and widgets show the remote state.
- Tracks in formats the receiver cannot play are skipped with a message.
- Real checks need a Cast device; they go to the owner's device checks.
