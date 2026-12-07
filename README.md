# 🗓️ AIO Myanmar Calendar

<div align="center">

<img src="assets/icon/icon-1024.png" alt="AIO Myanmar Calendar icon" width="180">

**The Myanmar calendar in your pocket: Myanmar and Western dates side by side, moon phases, astrology, holidays, events, and printable calendars you design yourself — in AIO Gold.**

[![Version](https://img.shields.io/badge/Version-1.4.1-D4AF37)](https://github.com/thantzinmyo/aio-myanmar-calendar/releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.8%2B-0175C2?logo=dart)](https://dart.dev/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android-lightgrey.svg)](https://github.com/thantzinmyo/aio-myanmar-calendar/releases)

[Download](#-download) • [Features](#-features) • [Screenshots](#-screenshots) • [Quick start](#-quick-start) • [Updates](#-updates) • [Architecture](#%EF%B8%8F-architecture) • [Contributing](#-contributing)

**Products by AIO HUB PSM** — ALL-IN-ONE • CONNECTED • PREMIUM

</div>

---

## 📱 Overview

AIO Myanmar Calendar shows every day in both calendars at once: the Western date, the Myanmar date and moon, Sabbath days, holidays and the traditional astrological days. Around that it adds what people actually plan with: events and class timetables, a holiday list with reminders, a merit diary and day notes, home-screen widgets with a live clock, and **Calendar Studio** for designing a calendar to print or share.

The interface is in Myanmar and English. Everything works offline — no login, no account, no Firebase, no tracking.

---

## ⬇️ Download

- **Website:** [calendar.aiohubpsm.app](https://calendar.aiohubpsm.app)
- **APK:** [GitHub Releases](https://github.com/thantzinmyo/aio-myanmar-calendar/releases) — download the universal APK, or the split APK for your device (arm64-v8a, armeabi-v7a, x86_64). AAB is also attached for store use.
- Releases are built automatically by GitHub Actions when a version tag (for example `v1.4.1`) is pushed.

---

## ✨ Features

### 🗓️ Home calendar

- Myanmar and Western dates in one month grid, with the moon, holidays, Sabbath and events on each day
- **12 grid layouts**, with **Almanac** as the default: lunar day, moon, holiday, events and a strip for Sabbath and good or careful days
- **5 themes** (Red, Blue, Jade, Thingyan, Gold), each in Light / Dark / System, plus **Custom Colours** — pick one accent and the whole light/dark scheme follows. **AIO Gold** is the default
- A live clock ticks every second in the hero (HH:MM:SS, Myanmar time), plus a month and year picker
- Search lives in the top bar; the bottom nav is Calendar / Views / Events / Studio / Convert / Settings

### 🌙 Day details and astrology

- Myanmar date, Sasana year, Buddhist era and the Shan year
- Moon phase with a countdown to the next full moon, new moon and Sabbath
- Astrology said the way people say it: **ဥပုသ် နေ့**, **ရက်ရာဇာ**, **ပြဿဒါး နေ့**, **ဘင်္ဂဖွား**, **လူ နက္ခတ်**, **ဘဒြ နှစ်**
- A Nagahle compass showing which way the dragon's head turns

### 🏮 Holidays

- Every public, religious and cultural holiday — **18 public holidays**, counted from the data, not hardcoded — searchable and filterable
- Holiday details, and a per-holiday "remind me" button (day before, at your chosen time)
- Variable-date holidays (Eid, Deepavali, Chinese New Year, Shan New Year) never show a fake date

### 👀 Views

- **Week**: 7 days with Myanmar dates and moon
- **Myanmar month**: a Myanmar month laid out by its waxing and waning fortnights
- **Agenda**: the next 30 days — holidays, Sabbath days, moon days, events and notes
- **Day View**: pick a date and open its details
- **Merit diary**: donation, 5/8 precepts, meditation minutes, with a monthly summary
- **Notes**: one note per calendar day, marked with a dot on the grid
- **Good days**: ရက်ရာဇာ days without ပြဿဒါး for the next 30 days
- **Explore**: Holidays (18 public holidays) and Good days, reachable from inside Views

### 📌 Events

- A horizontal **day strip** that scrolls both ways — past days included — with a "..." menu (Pick a date / Jump to today / Refresh / Categories)
- **New Event form**: title, description, multiple dates, all-day, category (Personal / Work / Religious / Family / Health), priority (Low / Normal / High / Urgent), location, tags, colour and reminders
- Daily, monthly and yearly repeats; change or skip a single occurrence
- **Weekly timetables**: pick several weekdays, every N weeks, and when it ends
- **Multiple dates**: one event on any set of days, picked on the Myanmar calendar
- Categories, priorities, locations, tags and reminders — all stored locally only

### 📍 Location

- **All 334 Myanmar townships** across all 7 states, 7 regions and Naypyidaw, searchable in Myanmar and English, grouped by state/region
- **GPS auto-detect** picks the nearest township; denial falls back gracefully to manual picking
- The saved location is shown in Settings and offered as a quick pick in the New Event form

### 🔔 Notifications and alarms

- Per-event reminder (15 minutes / 1 hour / 1 day before)
- Holiday, Sabbath and full-moon reminders, with a dedicated Reminders screen and time pickers
- **Permissions at first launch**: the app asks once, in Burmese, for Notifications, Exact alarm and Location, with a plain reason for each — denial never blocks entry. A Permissions row in Settings shows live status
- High-importance alarm channel with sound. Android 13+ needs notification permission and exact alarms need the exact-alarm permission — grant both in system Settings, or reminders may be late

### 🎨 Calendar Studio

- Design a wall, desk, social or story calendar from **23 original presets** (Myanmar art: pagoda, lacquer, jade, lotus) — Browse presets, a detail sheet, then a **3-step setup** (Calendar / Theme / Format: page size, bleed, safe margin, output)
- **Project list** with save/import; the editor pages through **all months** of a project (12 months = 12 pages)
- Export to **PDF or PNG, one real month-grid page per month** — Myanmar + Western dates, day-type markers and theme colours on every page
- The 8 built-in templates stay as the custom-design row

### 🔄 Converter

- Myanmar ↔ Western date conversion
- Date difference and date arithmetic
- Moon phase finder

### 📲 Widgets

- **Android**: four real native home widgets — **Today** (day + Myanmar/Western date + moon), **Moon** (phase + days to full moon), **Week** (7-day strip), **Countdown** (days to the next public holiday)
- Every widget shows a **live clock (HH:MM:SS)** that ticks every second, and tapping a widget opens the matching page
- Glass styling to match the app. iOS WidgetKit is not included

### 🎛️ Personalisation

- 5 themes + Custom Colours, light and dark, with App Style (Automatic / Clear / Material)
- **Font screen**: 8 fonts + font size slider (0.85–1.30) with a live Myanmar preview, applied across the whole app
- **Display Preferences**: Easy Reading (larger, higher-contrast grid text), Grid Layout picker, Week Start (Monday / Sunday) — the month grid follows all three
- App language and calendar language set separately (Myanmar / English / Zawgyi)
- Week start, time zone and display options
- In-house AIO promos only: a slim banner promoting AIO's own products (VPN, Recap Bot, AIO DL Bot, Watching Zone, AIOcut). No AdMob, no third-party ad SDK, no tracking

---

## 📸 Screenshots

<div align="center">

| Home (AIO Gold) | Day details | Holidays | Views |
| :---: | :---: | :---: | :---: |
| ![Home](test/goldens/home_default.png) | ![Day details](test/goldens/day_detail.png) | ![Holidays](test/goldens/holidays.png) | ![Views](test/goldens/views.png) |

| Converter | Calendar Studio | Settings | Studio editor |
| :---: | :---: | :---: | :---: |
| ![Converter](test/goldens/converter.png) | ![Calendar Studio](test/goldens/studio.png) | ![Settings](test/goldens/settings.png) | ![Studio editor](test/goldens/studio_editor.png) |

</div>

---

## 🚀 Quick start

### Prerequisites

- Flutter 3.50+ with Dart 3.8+
- Android Studio or VS Code with the Flutter tools

### Run locally

```bash
git clone https://github.com/thantzinmyo/aio-myanmar-calendar.git
cd aio-myanmar-calendar
flutter pub get
flutter run
```

### Release builds

Release APKs and the AAB are built by GitHub Actions (see [`.github/workflows/build.yml`](.github/workflows/build.yml)) — push a tag and they are attached to the GitHub Release automatically:

```bash
git tag v1.4.1
git push origin v1.4.1
```

To build locally instead:

```bash
flutter build apk --release          # universal APK
flutter build apk --release --split-per-abi
flutter build appbundle --release    # AAB
```

---

## 🔄 Updates

The app checks GitHub Releases for a new version (no Firebase, no server of its own):

- **Optional update**: a dialog offers the new version with release notes
- **Forced update**: when the minimum supported build is exceeded, the app asks to update before continuing
- Update checks and the promo banner both read from the same GitHub raw base as the release feed

---

## 🏗️ Architecture

A single Flutter app, organised by feature:

```text
aio-myanmar-calendar/
├── lib/
│   ├── main.dart                    # App entry, theme + font scale wiring
│   ├── models/                      # Calendar day, event, merit entry, day note
│   ├── services/                    # Calendar engine, settings, notifications,
│   │                                # widgets, promo + update checks, permissions
│   ├── screens/                     # Home, Day Detail, Holidays, Events, Views,
│   │                                # Merit, Notes, Good Days, Studio, Converter,
│   │                                # Settings, About, Font, Reminders, Location
│   ├── themes/                      # 5 palettes + custom colours
│   ├── widgets/                     # GlassCard, LiveClock, month grid
│   ├── data/                        # Holidays, promos, Myanmar townships
│   └── ads/                         # In-house promo banner (no ad SDK)
├── android/                         # App + 4 native widgets (TextClock)
├── assets/fonts/                    # The 10 bundled Myanmar fonts
├── design/                          # Design previews (mockups)
├── test/                            # Unit + golden tests (461 tests)
├── docs/                            # Website — calendar.aiohubpsm.app
└── .github/workflows/               # build.yml (APK/AAB + Release), pages.yml
```

### Stack

- Flutter and Dart, `provider`, `shared_preferences`
- `flutter_local_notifications` + `timezone` for reminders; `home_widget` for Android widgets
- `pdf` + `printing` for Calendar Studio export
- GitHub Actions for APK/AAB builds and GitHub Pages for the website

---

## 🤝 Contributing

```bash
flutter pub get
flutter analyze                                   # static analysis (0 errors)
flutter test                                      # every test (461 tests)
```

---

## 📝 License

MIT. See [LICENSE](LICENSE).

## 📞 Support

- **Channel:** [AIO HUB PSM](https://t.me/aiohubpsmshop)
- **Admin:** [DoubleT2245](https://t.me/DoubleT2245)
- **Support group:** [AIO HUB PSM Support](https://t.me/aiohubsupport)
- **Issues:** [GitHub Issues](https://github.com/thantzinmyo/aio-myanmar-calendar/issues)
- **Website:** [calendar.aiohubpsm.app](https://calendar.aiohubpsm.app)

<div align="center">

**Developer By Thant Zin Myo**

**Products by AIO HUB PSM**

</div>
