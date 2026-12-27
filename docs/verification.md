# Fieldnote validation evidence

**Verified December 27, 2026.** This is a synthetic, AI-assisted portfolio demonstration. Neither real inspection records nor any employer system was involved.

Tested source commit: `027d70bf2cc93e1529e26f93e18d4b5f989b4434`.

[GitHub Actions · Verify mobile demo #2](https://github.com/iamafaqashfaq/fieldnote-mobile-demo/actions/runs/52156214196) — completed successfully.

| Check | Observed result |
| --- | --- |
| Flutter package restore | Passed |
| Flutter static analysis | No errors/warnings; seven informational compatibility/style notices |
| Flutter automated tests | 12 passed (11 controller/domain + one 390 × 844 widget workflow) |
| Production Flutter web build | Built build/web |
| Actual browser smoke | Real installed Flutter web build, 390 × 844 headless Chrome viewport; toggled connection, checked localStorage and reloaded successfully |
| Native host bootstrap | Generated Android and iOS host wrappers; installed checked-in store adapters |
| Android APK | Debug compilation succeeded; result app-debug.apk on CI runner |
| iOS compilation/device checks | Not performed; no Xcode or native device/emulator execution verified |

The earlier [CI #1](https://github.com/iamafaqashfaq/fieldnote-mobile-demo/actions/runs/52155901632) passed 11 domain tests and exposed a compact header overflow and ambiguous widget-test scroll finder. Both were corrected. CI #2 ran the corrected code.

An additional direct-Dart smoke check in `tool/api_smoke.dart` passed durable lost-acknowledgement replay, stale version rejection, a second conflict, explicit rebase and snapshot JSON round-trip.

The dashboard and offline-reopened screenshots are genuine image captures from the built Flutter web app in the browser smoke test, not illustrations, native device screenshots or employer materials.

Android debug compilation shows the source builds for Android; it does not establish native runtime correctness. No signed release, app store deployment, native device test, external network writing or real production integration is claimed.

The documentation-only screenshot/evidence commit leaves the tested application, test code and workflow unchanged.

