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

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
```

API base defaults to staging. Override with:

```bash
flutter run --dart-define=ROAMKIT_API_BASE_URL=https://api.staging.roamkit.net
```
