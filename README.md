# RoamKit Status

Consumer Android app for read-only eSIM status. The user types or scans a
Matching ID. The app calls `POST /api/v1/public/esim/status/` and shows the
cached snapshot (usage, expiry, plan, coverage, auto top-up).

| Field | Value |
|-------|--------|
| `applicationId` | `net.roamkit.status` |
| App name | RoamKit Status |

## v1

- Manual Matching ID or on-device QR parse (`LPA:1$…`).
- Only the parsed Matching ID is stored, in encrypted storage.
- Android backup is disabled.
- Camera is used only while the scanner is open.
- `packages` from the API may be `null`; the plan card is the reliable display.

Flutter SDK is pinned in `.flutter-version` (**3.32.7**). Use that SDK for
`pub get`, analyze, test, and APK builds. Do not regenerate `android/` with
another Flutter (AGP 9 / Gradle 9 breaks CI).

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
```

API base defaults to staging. Override with:

```bash
flutter run --dart-define=ROAMKIT_API_BASE_URL=https://api.staging.roamkit.net
```

### Signed production APK

Every push to `main` runs **Release APK**: signed `--release` against
`https://api.roamkit.net` (never mock). Sideload:

https://github.com/roamkit-net/roamkit-status-apk/releases/latest/download/roamkit-status.apk

Repo secrets (not in git): `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEYSTORE_ALIAS`.

Local signed release: copy `android/key.properties.example` →
`android/key.properties`, then:

```bash
flutter build apk --release --dart-define=ROAMKIT_API_BASE_URL=https://api.roamkit.net
```
