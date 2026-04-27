# SalahGuard: App Description & Features Overview

Welcome to **SalahGuard**, a modern, comprehensive digital wellbeing application designed specifically for Muslims. SalahGuard seamlessly merges the core aspects of Islamic daily life—prayer and reading the Quran—with modern Android device management to help users stay focused and consistent in their Deen (faith).

This document serves as a complete overview of all the features and capabilities built into SalahGuard.

---

## 1. Digital Wellbeing & Prayer Lock (Core Feature)
SalahGuard's most unique feature is its strict digital wellbeing lock mechanism. 

- **Automatic Distraction Blocking:** When a prayer time arrives (e.g., Dhuhr), the app enters "Lock Mode". If the user tries to open a distracting app (like Social Media, YouTube, or Games), SalahGuard instantly intercepts the action using Android's `UsageStatsManager` and draws a secure, un-dismissible **Lock Screen Overlay** on top of the screen.
- **Background Persistence:** This is powered by an aggressive background service and `flutter_overlay_window`, meaning the lock works flawlessly even if SalahGuard is closed or swiped away from the recent apps list.
- **Manual Toggle:** Users have the flexibility to toggle the prayer lock on or off directly from the Settings page.

## 2. Real-Time Prayer Times & Next Prayer Tracking
SalahGuard ensures you never miss a prayer by providing dynamic, highly accurate timings based on your physical location.

- **GPS Integration:** The app uses the device's GPS to fetch the user's exact coordinates.
- **AlAdhan API Sync:** It communicates with the trusted AlAdhan API to download the exact prayer times for the day.
- **Local Caching:** To preserve battery and data, prayer times are cached locally using `SharedPreferences`. The app works entirely offline once the day's timings are fetched.
- **Dynamic Countdown:** The Home Screen features a prominent, beautifully designed card that highlights the *Next Upcoming Prayer* and displays a live countdown timer showing exactly how many hours and minutes are left.

## 3. The Complete Digital Quran Reader
SalahGuard features a fully functional, offline-capable Quran reading experience.

- **114 Surahs:** Users can browse through a clean list of all 114 Surahs.
- **Kanzul Iman Translation:** The app integrates the highly respected Ahmed Raza Khan (Kanzul Iman) translation, allowing users to read the original Arabic text alongside the English translation.
- **Bookmark System:** Users can tap the bookmark icon on any specific Ayah (verse). The app locally saves these bookmarks in a SQLite database, allowing users to instantly jump back to where they left off via the "Bookmarks" tab.
- **Customizable Reading Experience:** Inside the settings, users can adjust the size of the Arabic font dynamically using a slider to make reading comfortable for their eyesight.

## 4. Gamified Quran Streaks (Cloud Synced)
To encourage daily reading habits, SalahGuard implements a "Streak" system, much like modern language learning apps or fitness trackers.

- **Daily Tracking:** Every day a user opens and reads a Surah, their streak increases by 1 (e.g., "🔥 5 Day Streak").
- **Cloud Persistence:** When the user logs in, their streak is automatically saved and synchronized to **Firebase Firestore**. If they switch phones or reinstall the app, their hard-earned streak is restored instantly.
- **Home Screen Badge:** The active streak is proudly displayed in the top right corner of the Home Screen to motivate the user every time they open the app.

## 5. Daily Hadith Integration
A source of daily inspiration.

- **Dynamic Loading:** The home screen fetches a random, authentic Hadith from the Hadeeth Encyclopedia API.
- **Beautiful UI Presentation:** It is displayed in an elegant card at the bottom of the Home Screen to provide a quick dose of Islamic knowledge at a glance.

## 6. Real-Time Admin Push Notifications
SalahGuard includes a direct line of communication between the app administrator and the users.

- **Firebase Cloud Messaging (FCM):** The app automatically generates a unique device token and saves it to the user's Firebase profile.
- **Targeted Announcements:** From the Firebase Console, the admin can instantly push announcements, reminders, or updates directly to the user's phone.
- **System Tray Alerts:** These notifications pop up in the standard Android notification bar, ensuring users see them even when the app is completely closed.

## 7. Authentication & Security
- **Google Sign-In:** Users can easily and securely log in using their existing Google accounts. No passwords to remember.
- **Firebase Auth Integration:** The app securely ties the user's Google ID to their data in Firestore, ensuring their bookmarks and streaks are private and safe.

## 8. Premium Aesthetics & Theming
SalahGuard was designed with a "FAANG-tier" aesthetic philosophy—prioritizing a rich, modern, and beautiful user interface.

- **Dark & Light Modes:** The entire app supports seamless switching between Light Mode and a deep, OLED-friendly Dark Mode. 
- **Glassmorphism & Gradients:** The UI utilizes modern design trends like glassmorphic overlays, deep forest green gradients, and gold accent colors to provide a premium feel that honors Islamic design heritage.
- **Minimalist Iconography:** The app features a custom-designed, professional app icon that symbolizes the protection of the *Deen*.
