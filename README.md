<p align="center">
  <img src="docs/screenshots/logo.png" alt="Place Finder logo" width="140">
</p>

<h1 align="center">Place Finder · دليل الأماكن</h1>

<p align="center">
  <b>"Where's the nearest pharmacy that's open right now?" — answered in one tap.</b><br>
  A bilingual (Arabic / English) Android app that finds what you need around you, tells you how long the
  <i>drive</i> really takes, whether it's open, and guides you there without leaving the app.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white">
  <img alt="Geoapify" src="https://img.shields.io/badge/Geoapify-places%20%2B%20routes-7A1F3D">
  <img alt="TomTom" src="https://img.shields.io/badge/TomTom-search%20%2B%20maps-DF1B12">
  <img alt="OpenStreetMap" src="https://img.shields.io/badge/OpenStreetMap-maps-7EBC6F?logo=openstreetmap&logoColor=white">
  <img alt="RTL" src="https://img.shields.io/badge/Arabic-RTL-800020">
</p>

<p align="center">
  <a href="https://github.com/Abood-ALdeek/place-finder/raw/main/release/place-finder.apk">
    <img alt="Download the Android APK" src="https://img.shields.io/badge/Download-APK-3DDC84?logo=android&logoColor=white">
  </a>
  <a href="https://www.linkedin.com/feed/update/urn:li:activity:7535761779214213120/">
    <img alt="Watch the video on LinkedIn" src="https://img.shields.io/badge/Watch-video-0A66C2?logo=linkedin&logoColor=white">
  </a>
</p>

<p align="center">
  <img src="docs/screenshots/cover.png" alt="Place Finder screens" width="900">
</p>

---

## The idea

Map apps are great at addresses and terrible at everyday questions: *which pharmacy near me is open at 1 am?
which fuel station is actually closest by road, not as the crow flies? when is the next prayer?* Place Finder is
built around those questions. Pick a need — pharmacy, hospital, fuel, ATM, café, barber, EV charger and 70 more —
and get real places around you, sorted by **real driving time**, with an honest open / closed badge.

It started for Jordan (Arabic first, local opening-hour habits, Friday weekends) and works anywhere the map
data reaches.

## See it move

▶️ Full walkthrough video: [store/place-finder-demo.mp4](store/place-finder-demo.mp4)

<p align="center">
  <img src="docs/screenshots/demo.gif" alt="Place Finder walkthrough" width="300">
</p>

## Screenshots

| Home | Results by road time | Place details |
|---|---|---|
| <img src="docs/screenshots/shot-1.png" width="260"> | <img src="docs/screenshots/shot-2.png" width="260"> | <img src="docs/screenshots/shot-3.png" width="260"> |

| In-app route | Live weather | Prayer times & Qibla |
|---|---|---|
| <img src="docs/screenshots/shot-4.png" width="260"> | <img src="docs/screenshots/shot-5.png" width="260"> | <img src="docs/screenshots/shot-6.png" width="260"> |

## What it does

**Finding places**
- 76 categories in sections (health, food, cars, shopping, services…), plus free search and **voice search** in Arabic
- "Nearest to you now" shortcuts: one tap opens the closest pharmacy, hospital, fuel station or ATM — preferring ones that are open
- Results from two sources (Geoapify + TomTom), merged and de-duplicated, then **re-sorted by real road time** from a routing matrix
- Open / closed badges; when a place has no hours, the app estimates from local habits ("likely open") instead of guessing wrong
- Filters (open now, has a phone number), sorting, favourites and recent searches

**Getting there**
- Place page with map, call, **WhatsApp** for mobile numbers, and share as a Google Maps link
- In-app navigation with the route on the map, distance and time, and **automatic re-routing** if you go off course

**Everyday extras**
- **Emergency (SOS)**: the right emergency number for your country, send your location by WhatsApp, nearest hospital / open pharmacy / police
- **Prayer times** calculated on the phone, and a **Qibla compass** with calibration tips
- **Live weather** for your exact location with an animated sky
- **Fuel prices** with a fill-up calculator

**Feel**
- Arabic ⇄ English with full RTL; animated splash, onboarding, gold arabesque background, living icons and smooth transitions

## How it's built

```mermaid
flowchart LR
  A[Flutter app] --> B[Geoapify<br/>places · routing matrix · routes]
  A --> C[TomTom<br/>search · map tiles]
  A --> D[Open-Meteo<br/>weather]
  A --> E[OpenVan.camp<br/>fuel prices]
  A --> F[adhan<br/>prayer times, on device]
  A --> G[GPS + compass]
```

| Layer | Tools |
|---|---|
| App | Flutter 3.50, Dart, `material_ui`, `flutter_map`, `geolocator`, `flutter_compass`, `speech_to_text`, `adhan` |
| Data | Geoapify Places / Routing / Route Matrix, TomTom Search + map tiles, OpenStreetMap, Open-Meteo, OpenVan.camp |
| Quality | Unit tests for opening hours, categories and features; screens rendered to PNG in tests for previews |

**Worth mentioning**
- **Road time, not distance** — the 40 closest results get a routing-matrix call, so "nearest" means the quickest to reach.
- **Honest hours** — public data rarely has opening hours in Jordan, so the app separates *open* from *likely open* using typical hours per category and the local weekend.
- **Recorded from the real app** — the screenshots and video here come from the app running in a test with live data, no emulator.

## Run it

```bash
cp keys.example.json keys.json   # add your Geoapify key (TomTom key optional: extra results + map)
flutter pub get
flutter run
```

Weather and fuel data need no key. Fuel prices: data by [OpenVan.camp](https://openvan.camp), CC BY 4.0.

---

<p align="center">Designed and built by <b>Abood Aldeek</b></p>
