# Rajasthani Ras

A Flutter app for browsing Rajasthani idioms, saving favorites locally, and sharing idiom cards.

## Firebase setup

The app reads Firebase options from compile-time `dart-define` values. Get the values for the Firebase app you registered for the target platform, then run with:

```powershell
flutter run `
  --dart-define=FIREBASE_API_KEY=your-api-key `
  --dart-define=FIREBASE_APP_ID=your-app-id `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id `
  --dart-define=FIREBASE_PROJECT_ID=your-project-id
```

`FIREBASE_AUTH_DOMAIN` is optional and is only needed by web authentication features. No authentication is used for browsing.
For web Analytics, also provide `FIREBASE_MEASUREMENT_ID` from the Firebase web app configuration.

## Analytics, Crashlytics, and push notifications

The app logs category selection, submitted searches (query length only), favorite changes, screen views, and notification receipt/open events to Firebase Analytics. Events include a `tag` parameter; category and favorite events also include their `category_id`. Uncaught Flutter and platform errors are sent to Crashlytics on Android and iOS.

On Android and iOS, the app requests notification permission on first launch. After permission is granted, it subscribes the device to the `all_users` FCM topic. Send a Firebase Cloud Messaging notification to that topic to reach subscribed devices. Android foreground notifications are displayed locally; iOS foreground notifications use the system presentation settings. An optional string `tag` in the FCM data payload is included with notification Analytics events.

The minimum iOS deployment target is 15.0 to meet the Firebase SDK requirements. For iOS push delivery, enable the Push Notifications capability for the Runner target and configure an APNs authentication key in Firebase Console under Project Settings > Cloud Messaging. For automatic iOS Crashlytics symbol uploads, provide the Firebase app ID file (`ios/firebase_app_id_file.json`) before running CocoaPods installation; otherwise reports may lack readable symbols. Test push on a real device with notification permission enabled. Android requests `POST_NOTIFICATIONS` at runtime on supported Android versions.

Create these Firestore collections:

- `quotes`: `rajasthaniText` (string), `hindiMeaning` (string), `englishMeaning` (string), `categoryId` (string), `isPublished` (boolean), `sortOrder` (number, optional), and `romanTransliteration` (string, optional).
- `themes`: `name` (string), `imageUrl` (public HTTP(S) image URL), `isActive` (boolean), and `sortOrder` (number, optional).

Supported category values are `funny`, `daily_chat`, `roasting`, `swag`, `trending_now`, and `yaarana`. Category matching ignores case and treats spaces or hyphens as underscores, so values such as `Daily Chat` and `daily_chat` match. Theme images may be hosted on different domains. On web, image hosts must allow the app to load their images; image export and sharing are mobile-only.

Share-preview backgrounds are matched to the saying's category using the theme `name`, ignoring case and treating spaces, hyphens, and underscores equivalently. When a category match exists, only those themes are offered; if none match, the preview offers all active themes.

On Android and iOS, `cached_network_image` uses a disk cache with a one-year stale period (up to 500 images). The cache is keyed by the full image URL, including its domain. To publish an updated image, change its URL so clients fetch a new cache entry. Cache data can still be removed by the operating system. Web uses browser image loading and does not have the same persistent disk-cache guarantee.

Use Firestore security rules to allow public reads only for published idioms and active themes, and deny client writes. Manage content through the Firebase console or a trusted admin tool. The Firebase client configuration values are not authorization; never rely on them to secure Firestore.

## Local data

Favorites are stored in a local Sembast database (mobile file storage and browser IndexedDB). They are device/browser-local and are not synced between devices.

## Run and test

```powershell
flutter pub get
flutter run
flutter test
flutter analyze
```

Google Mobile Ads uses Google's test app and banner IDs in mobile debug/profile builds. Ads are disabled in release builds. Banner ads are shown on Android/iOS only in development; no interstitials are used.
