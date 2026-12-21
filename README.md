# Daily Digest

iPhone app and WidgetKit widget for a dark daily digest: weather, calendar, news, Dow, S&P 500, Bitcoin, and Ethereum.

## Open in Xcode

1. Open `DailyDigest.xcodeproj` on a Mac with Xcode 27.
2. Select the **DailyDigest** target, set your Team, and confirm the App Group `group.com.ljasin.DailyDigest` exists for both the app and the widget.
3. Run on an iPhone or the iPhone Duo simulator (iOS 27).
4. Grant Calendar, Reminders, and Location access when asked.
5. On the Home Screen, add **Daily Digest** and resize it to extra-large portrait (4×6). Large (4×4) is also supported.

## Widget size

The largest iPhone Home Screen family is `systemExtraLargePortrait`, documented by Apple as available on the iOS Home Screen starting in iOS 27. Landscape `systemExtraLarge` remains iPad/Mac.

## Data sources

No API keys are required.

| Section | Source | Notes |
| --- | --- | --- |
| Weather, hourly, UV, sunset | [Open-Meteo](https://open-meteo.com/) | Uses the phone’s current location |
| Air quality | Open-Meteo Air Quality | US AQI |
| News | NPR News RSS | Public feed |
| Dow / S&P 500 | Yahoo Finance chart endpoint | Unofficial public quote; labeled with the session, e.g. Fri close |
| Bitcoin / Ethereum | CoinGecko simple price | Public, rate-limited |
| Calendar / reminders | EventKit | Sample events until access is granted |

If a live request fails, that section falls back to labeled sample data.

## Install on a device

This repository does not include signing certificates. On a Mac:

```bash
xcodebuild -project DailyDigest.xcodeproj -scheme DailyDigest -destination 'generic/platform=iOS' -allowProvisioningUpdates
```

Then install from Xcode onto the paired iPhone Duo.
