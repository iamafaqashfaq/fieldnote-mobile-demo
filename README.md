# Fieldnote · Offline-first mobile inspections

An **AI-assisted, synthetic portfolio demonstration** of mobile-first Flutter/Dart engineering. Fieldnote is not an employer's application, contains no real inspection records, and makes no network writes. The in-process API is intentionally simulated.

## Actual Flutter app preview

Real screenshots of the built Flutter web app at a 390 × 844 mobile viewport. The right-hand image shows the offline state retained after page reload; these are not native-device screenshots.

<img src="docs/screenshots/dashboard.jpg" width="280" alt="Fieldnote mobile dashboard"> <img src="docs/screenshots/offline-reopened.jpg" width="280" alt="Fieldnote mobile dashboard reopened offline">

## What it demonstrates

- Four fictional field inspections, required checklists, issue notes and mobile-first navigation.
- Local-first persistence: an inspection is recorded in a durable queue before attempting to sync.
- Explicit connectivity toggle, retryable failures and optimistic concurrency.
- Stable random operation IDs and server receipts prevent duplicate writes after a lost acknowledgement.
- Conflicts display the remote and local versions and cannot be silently overwritten: a deliberate decision is required. If the reviewed remote version changes again, another conflict is shown.
- Small layered architecture: immutable domain snapshots, named storage/API ports, injected adapters and Flutter's Listenable state updates.
- Browser persistence uses localStorage. Android adapter uses app-private SharedPreferences with synchronous commit; iOS adapter atomically replaces a JSON file in the app's support directory.

## Run

Use Flutter stable 3.50.4 (Dart 3.14.4). The web build is supported as a mobile viewport preview; it is not a native device test.

```sh
flutter pub get
flutter test
flutter run -d chrome
```

For native mobile, generate standard Android/iOS host wrappers with the SDK, installing the checked-in storage bridge into each newly generated wrapper:

```sh
bash tool/bootstrap_mobile.sh
flutter run -d <your-device-id>
# Android debug build; Android SDK and appropriate Java/Gradle required
flutter build apk --debug
# iOS needs macOS/Xcode
flutter build ios --simulator
```

Generated host wrappers are ignored, not real app-source changes. The script does not overwrite existing wrappers; start from a fresh checkout to regenerate. Debug APK only; no store signing, deployment or distribution.

## Try the offline workflow

1. Tap **Online** to enter offline simulation.
2. Open an assigned inspection, check all three items and select Pass or Issue found (issues require a note).
3. Save. The inspection is queued. Restart the app or reload the same browser origin to see it persist.
4. Open **Sync queue**, switch back online, and tap **Sync now**.
5. To simulate a conflict, queue another inspection offline and tap **Simulate remote change** on that queue entry before reconnecting. The API rejects the obsolete revision. Review the remote details and select **Keep my inspection** or **Use server version**.
6. Under **Demo**, select **Interrupt next sync** to emulate a network failure. Retrying uses the same persisted operation ID.

## Architecture

```text
Flutter view -> FieldController -> JsonStore (client snapshot)
                     |
                     +-> InspectionApi -> DemoInspectionApi
                                          -> JsonStore (separate server/receipts)
```

A real deployment would replace the in-process API with HTTP and server-side durable storage, authentication and network detection. This prototype uses a deliberate simulated-online toggle, one client instance, single-key record replacement and no external services. It does not model concurrent independent clients/tabs, real connectivity, auth or physical safety procedures. Demo storage is unencrypted and only intended for fictional data; do not enter sensitive information.

## Verification

Automated controller tests cover offline restart, lost acknowledgement, retry, conflicting versions including a second change during review, explicit server choice, incomplete checklist, duplicate requests, independent jobs and corrupted local records. The Flutter widget test exercises the mobile workflow at 390 × 844.

[CI verification #2](https://github.com/iamafaqashfaq/fieldnote-mobile-demo/actions/runs/52156214196) succeeded: **12 tests passed**, static analysis (no errors/warnings), production Flutter web build, real 390 × 844 browser render/persistence smoke, native wrapper generation and Android debug APK compilation. See [verification details](docs/verification.md). iOS compilation, actual Android/iOS device execution and app store deployment are not verified.
