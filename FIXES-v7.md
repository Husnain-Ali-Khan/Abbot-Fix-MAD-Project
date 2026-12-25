# AbbotFix v7 fixes (25 Dec 2026 phone report)

Fixed from `AbbotFix-Phase1-Project-v6-fixed.zip`:

1. **Provider Reject button invisible** — it set only white text/border,
   so it inherited the theme's white outlined-button background
   (white-on-white). Now pinned red background (`#DC2626`) + white
   text/icon, in enabled and disabled states.
   File: `lib/screens/provider/incoming_request_screen.dart`

2. **Provider Active Job screen blank under the title** and
3. **Customer Track Provider screen blank white page** — same root
   cause: `CenteredActionRow` (Directions/Call/Chat, Call/Chat) was a
   `CrossAxisAlignment.stretch` Row inside a Card/Column in a
   `ListView`, where height is unbounded. Layout threw
   "BoxConstraints forces an infinite height" and the whole body
   rendered blank. The row now has a fixed 72px height.
   File: `lib/widgets/common_widgets.dart`
   (This also fixes the provider Directions screen, which uses the
   same row and would have been blank too.)

4. **Map provider pin position** — `MapPlaceholder` computed the pin's
   top from `constraints.maxHeight`, which is infinite inside a
   `ListView`, putting the pin at infinity. It now uses the map's
   fixed height and clamps the pin inside the map.
   File: `lib/widgets/map_placeholder.dart`

## Verification

- New regression tests: `test/v7_blank_screens_test.dart`
  (map in ListView, Active Job content, Track Provider content,
  Reject contrast, Directions content). These failed before the fix
  with the infinite-height exception and pass after it.
- `flutter analyze`: no issues.
- `flutter test`: 39/39 passed.
- Not verified: run on a physical phone (no Android SDK/device on
  Muse's machine). Please run on the Oppo and confirm Reject,
  Active Job and Track Provider all show content.

## How to use

Extract over your existing project (or extract fresh), then from the
project root `F:\AbbotFix\abbotfix-app`:

```powershell
F:\flutter-sdk\bin\flutter.bat pub get
F:\flutter-sdk\bin\flutter.bat run
```

Nothing committed or pushed.
