# Quran Companion (قرآن كومبانيون)

> A serene, offline-first Flutter study companion for personal Quran reading, reflection, and understanding—powered by **Google Gemini AI** and optional **Appwrite Cloud Sync**.

---

## ⚠️ AI & Privacy Notice

- **AI-Powered Content**: This app uses **Google Gemini AI** (with your own personal Gemini API key) to identify Mushaf pages, generate study guides, translate explanations to Urdu, answer passage questions, and fetch related Hadiths.
- **Keep Private Info Out**: Please **do not** include sensitive personal, financial, or private information in uploaded photos, Q&A prompts, or synced notes. When you scan a page or ask a question, that specific image/prompt is sent to Google's Gemini API for processing.
- **Educational Aid Only**: AI-generated explanations and Hadith summaries are study aids—not formal Islamic rulings (*fatwas*). Always verify Hadith references (direct **Sunnah.com** search links are provided) and consult qualified scholars for religious rulings.

---

## 🌟 Key Features

- **📸 Mushaf Page Scanning**: Photograph or upload a page from your physical Mushaf to identify the Surah and verse range using Gemini Vision.
- **📖 Surah Overview & Manual Passage Picker**: Explore any of the **114 Surahs** in full (**Surah Overview**) or pick a specific verse range.
- **🌐 Bilingual Study Guides (English & Urdu)**:
  - Arabic verses, translations, and plain-language explanations
  - Switch between **English** and **Urdu (اردو)** anytime, with built-in text-to-speech audio
  - Historical context, related narratives, practical lessons, scholarly perspectives (*Tafsir*), and spiritual reflections
  - **Ask Gemini** contextual Q&A scoped to the current passage
- **📜 On-Demand Hadiths Tab**: Fetch authentic Hadiths related to the current Surah/passage on the spot (not stored in local/cloud storage) with **Sunnah.com** reference links and one-tap citation copy.
- **🤖 Live Gemini Model Switcher & Health Check**: Automatically fetches the latest `generateContent`-capable Gemini models from Google's API (no hardcoded list) with **Active** and live availability badges (*Active & Ready*, *High Demand*, *Rate Limited*, *Unavailable*).
- **☁️ Offline-First + Optional Cloud Sync**:
  - Works 100% offline using local SQLite (`sqflite`) for Reading Journey, calendar tracking, bookmarks, and notes.
  - Sign in with **Google** (Appwrite Auth + Document Security) to sync your reading sessions and bookmarks privately across your devices.
- **🔄 In-App Updates**: Automatically checks **GitHub Releases** for newer **Android `.apk`** and **iOS SideStore `.ipa`** builds.

---

## 📥 Installation

1. Download the latest release from [**GitHub Releases**](https://github.com/s-Hames/quran_companion/releases/latest):
   - **Android**: Download `app-release.apk` and install it.
   - **iOS (SideStore)**: Download `QuranCompanion.ipa` and install/refresh via **SideStore**.
2. Open **Settings** → **Gemini AI Configuration** and enter your personal API key from [Google AI Studio](https://aistudio.google.com/).
   - *(Without an API key, the app runs in **Demo Mode** with sample guides so you can still explore the UI, calendar, and bookmarks.)*

---

## 🚀 Development & Building

### Prerequisites
- Flutter `3.41.6` (Dart `3.11+`)
- Android SDK / Xcode (for mobile builds)

### Setup
```bash
# 1. Install dependencies
flutter pub get

# 2. (Optional) Create local .env for development
cp .env.example .env
# Add GEMINI_API_KEY=... inside .env

# 3. Analyze & run tests
dart analyze lib test
flutter test

# 4. Run app
flutter run
```

### Building & Releasing
- **Android APK**: `flutter build apk --release`
- **iOS IPA (no codesign, for SideStore)**: `./tool/build_ipa.sh`
- **Automated GitHub Release (APK + IPA)**:
  ```bash
  ./tool/release.sh 1.0.3
  ```
  This bumps `pubspec.yaml`, commits, pushes a `v1.0.3` tag, and triggers [`.github/workflows/release.yml`](.github/workflows/release.yml) to build and publish both `app-release.apk` and `QuranCompanion.ipa` to GitHub Releases.

---

## 📁 Project Structure

```text
lib/
├── main.dart                          # Entrypoint, dotenv, SQLite, Settings, Appwrite startup sync
├── app.dart                           # MaterialApp, 4-tab navigation, launch update check
├── core/
│   ├── constants/                     # Colors, 114-Surah catalog, Appwrite IDs
│   ├── theme/                         # Light & Dark Material 3 themes
│   └── utils/                         # Date formatting helpers
├── data/
│   ├── database/                      # SQLite schema & migrations
│   ├── models/                        # Profile, ReadingSession, Bookmark, QuranExplanation, RelatedHadith
│   └── repositories/                  # Profile, Reading, and Bookmark repositories
├── features/
│   ├── home/                          # Home screen, Upload, Manual Passage, Surah Overview
│   ├── journey/                       # Reading calendar & coverage stats
│   ├── bookmarks/                     # Saved bookmarks & notes
│   ├── settings/                      # Profiles, Gemini API & model picker, Cloud Sync, App Updates
│   ├── upload/                        # Camera/Gallery Mushaf scanning
│   ├── confirmation/                  # Detected passage verification
│   ├── passage_selection/             # 114-Surah & verse range selector / Surah Overview
│   └── exploration/                   # Study Guide & on-demand Hadiths tabs, Q&A, TTS
├── providers/                         # Riverpod state management
├── services/                          # GeminiService, AppwriteService, UpdateService, ImageService, TtsService
└── shared/widgets/                    # Reusable UI components & update dialog
```
