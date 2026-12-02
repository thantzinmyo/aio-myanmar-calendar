# 🗓️ AIO Myanmar Calendar

<div align="center">

<img src="assets/icon/icon-1024.png" alt="AIO Myanmar Calendar icon" width="180">

**The Myanmar calendar in your pocket: Myanmar and Western dates side by side, moon phases, astrology, holidays, events, and printable calendars you design yourself — in Soft Glass.**

[![Version](https://img.shields.io/badge/Version-1.0.0-D4AF37)](https://github.com/thantzinmyo/aio-myanmar-calendar/releases)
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

The interface is in Myanmar and English. Everything works offline — no login, no account, no Firebase, no tracking. Calculations come from [`myanmar_calendar_dart`](https://pub.dev/packages/myanmar_calendar_dart).

---

## ⬇️ Download

- **Website:** [calendar.aiohubpsm.app](https://calendar.aiohubpsm.app)
- **APK:** [GitHub Releases](https://github.com/thantzinmyo/aio-myanmar-calendar/releases) — download the universal APK, or the split APK for your device (arm64-v8a, armeabi-v7a, x86_64). AAB is also attached for store use.
- Releases are built automatically by GitHub Actions when a version tag (for example `v1.0.0`) is pushed.

---

## ✨ Features

### 🗓️ Home calendar

- Myanmar and Western dates in one month grid, with the moon, holidays, Sabbath and events on each day
- **12 grid layouts**, with **Almanac** as the default: lunar day, moon, holiday, events and a strip for Sabbath and good or careful days
- **14 themes**, with **Soft Glass** as the default: frosted glass everywhere — every card, row, dialog, bottom nav and empty state is translucent and blurred with a gold border. AIO Gold, Pagoda, Jade, Lacquer, Thadingyut, Thingyan and more stay selectable
- A live clock ticks every second in the hero (HH:MM:SS, Myanmar time), plus a month and year picker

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

### 📌 Events

- Daily, monthly and yearly repeats; change or skip a single occurrence
- **Weekly timetables**: pick several weekdays, every N weeks, and when it ends
- **Multiple dates**: one event on any set of days, picked on the Myanmar calendar
- Categories, priorities, locations, tags and reminders — all stored locally only

### 🔔 Notifications and alarms

- Per-event reminder (15 minutes / 1 hour / 1 day before)
- Holiday, Sabbath and full-moon reminders, with time pickers in Settings
- High-importance alarm channel with sound. Android 13+ needs notification permission and exact alarms need the exact-alarm permission — grant both in system Settings, or reminders may be late

### 🎨 Calendar Studio

- Design a wall, desk, social or story calendar from **8 original templates**
- Edit on the page: text, images, shapes, decorations, calendar grids and holiday legends
- Export to **PDF, PNG or JPEG**, every page at its own paper size

### 🔄 Converter

- Myanmar ↔ Western date conversion
- Date difference and date arithmetic
- Moon phase finder

### 📲 Widgets

- **Android**: four real native home widgets — **Today** (day + Myanmar/Western date + moon), **Moon** (phase + days to full moon), **Week** (7-day strip), **Countdown** (days to the next public holiday)
- Every widget shows a **live clock (HH:MM:SS)** that ticks every second, and tapping a widget opens the matching page
- Glass styling to match the app. iOS WidgetKit is not included

### 🎛️ Personalisation

- Soft Glass (default) and 13 more themes, light and dark
- Font size slider in Settings (0.85–1.30), applied across the whole app
- App language and calendar language set separately (Myanmar / English / Zawgyi)
- Week start, time zone and display options
- In-house AIO promos only: a slim banner promoting AIO's own products (VPN, Recap Bot, AIO DL Bot, Watching Zone, AIOcut). No AdMob, no third-party ad SDK, no tracking

---

## 📸 Screenshots

<div align="center">

| Home (Soft Glass) | Day details | Holidays | Views |
| :---: | :---: | :---: | :---: |
| ![Home](design/home_soft_glass.png) | ![Day details](design/day_detail.png) | ![Holidays](design/holidays.png) | ![Views](design/views.png) |

| Converter | Calendar Studio | Settings | Widget |
| :---: | :---: | :---: | :---: |
| ![Converter](design/converter.png) | ![Calendar Studio](design/studio.png) | ![Settings](design/settings.png) | ![Widget](design/widget_today.png) |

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
git tag v1.0.0
git push origin v1.0.0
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
│   │                                # widgets, promo + update checks
│   ├── screens/                     # Home, Day Detail, Holidays, Events, Views,
│   │                                # Merit, Notes, Good Days, Studio, Converter,
│   │                                # Settings, About
│   ├── themes/                      # 14 palettes, Soft Glass first
│   ├── widgets/                     # GlassCard, LiveClock, month grid
│   ├── data/                        # Holidays, promos
│   └── ads/                         # In-house promo banner (no ad SDK)
├── android/                         # App + 4 native widgets (TextClock)
├── assets/fonts/                    # The 10 bundled Myanmar fonts
├── design/                          # Design previews (mockups)
├── test/                            # Unit + golden tests (79 tests)
├── docs/                            # Website — calendar.aiohubpsm.app
└── .github/workflows/               # build.yml (APK/AAB + Release), pages.yml
```

### Stack

- Flutter and Dart, `provider`, `shared_preferences`
- [`myanmar_calendar_dart`](https://pub.dev/packages/myanmar_calendar_dart) for the calendar engine
- `flutter_local_notifications` + `timezone` for reminders; `home_widget` for Android widgets
- `pdf` + `printing` for Calendar Studio export
- GitHub Actions for APK/AAB builds and GitHub Pages for the website

---

## 🤝 Contributing

```bash
flutter pub get
flutter analyze                                   # static analysis (0 errors)
flutter test                                      # every test (79 tests)
```

---

## 🔗 Related packages

- [`myanmar_calendar_dart`](https://pub.dev/packages/myanmar_calendar_dart): Myanmar calendar calculations, holidays, astrology and translations in pure Dart

---

## 📝 License

MIT. See [LICENSE](LICENSE).

## 🙏 Acknowledgments

- Myanmar calendar calculations based on [Yan Naing Aye's algorithm](http://cool-emerald.blogspot.com/2013/06/algorithm-program-and-calculation-of.html)
- The Flutter and open-source community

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
