# SalahGuard 🕌

SalahGuard is a comprehensive Islamic digital wellbeing application built with Flutter. It helps Muslims maintain their daily prayers by tracking prayer times, offering a complete digital Quran, and encouraging consistency through daily streaks, all while providing a unique digital wellbeing lock screen that prevents app usage during active prayer times.

## 🚀 Key Technologies

- **Framework:** Flutter (Dart)
- **Backend:** Firebase (Firestore, Authentication, Cloud Messaging)
- **State Management:** Riverpod
- **Routing:** GoRouter
- **Local Storage:** SQLite (sqflite) & SharedPreferences
- **Background Tasks:** WorkManager & Android Overlay Window
- **APIs:** AlAdhan (Prayer Times), Hadeeth Encyclopedia

## 🛠️ Setup & Installation

1. **Clone the repository:**
   ```bash
   git clone <repository_url>
   cd salatguard_flutter
   ```

2. **Install Dependencies:**
   ```bash
   flutter pub get
   ```

3. **Firebase Configuration:**
   Ensure you have your `google-services.json` placed inside `android/app/` for Firebase Authentication and Push Notifications to work correctly.

4. **Run the App:**
   ```bash
   flutter run
   ```

## 🏗️ Architecture & Structure

The app follows a feature-first, domain-driven architecture:

- `lib/core/` - Core utilities, theming, and routing.
- `lib/data/` - Repositories, local storage, and external API integrations.
- `lib/domain/` - Data models (Prayer Times, Hadiths, User).
- `lib/features/` - UI and specific feature logic (Home, Quran, Lock Screen, Settings).

## 🔒 Permissions Required (Android)
To function correctly, SalahGuard requires:
- **Location Permission:** To fetch accurate, GPS-based prayer times via the AlAdhan API.
- **Display over other apps (Overlay):** To show the prayer lock screen over other apps.
- **Usage Access:** To detect when distracting apps are opened during prayer times.
- **Post Notifications:** To receive real-time admin announcements and background prayer alerts.

## 🤝 Contributing
Contributions are welcome. Please ensure that you run `flutter analyze` and resolve any warnings before submitting a pull request.
