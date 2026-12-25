# AbbotFix v3 fixes (25 Dec 2026)

All issues from the three-mode test report are fixed. The existing
screens and structure are kept. The core change: **one shared booking
list in `AppState` is the source of truth for customer, provider and
admin**, and the session + demo data are persisted on the phone with
the new `shared_preferences` package.

## New dependency

- `shared_preferences: ^2.3.2` added to `pubspec.yaml`.
  Run `flutter pub get` once after unzipping.

## What changed, per issue

### User mode
1. **Waiting screen no longer strands requests.** Pressing back (or
   Cancel) while waiting cancels the request and frees the provider
   from Busy, so he can be requested again. Leaving the screen any
   other way does the same, and stale pending requests are expired
   on app restart. The 6-second demo auto-accept is removed; the
   Waiting screen now has a **"Switch to \<provider\> to accept"**
   button that leaves the request alive so you can answer it as the
   provider on the same phone. Simulate Accept/Reject remain as
   extra demo aids.
2. **Login session persists.** Session (name, phone, role, provider
   id) plus demo data (registered providers, bookings, chat,
   reviews, complaints) are saved with shared_preferences and
   restored before the first frame. Restarting the app goes straight
   to your role home screen — no phone + OTP again.
3. **My Bookings filters** to the signed-in customer's bookings only
   (`AppState.myBookings`).
4. **Chat is per booking.** Messages are stored keyed by booking id
   (`chatByBooking`), `ChatScreen` requires a `bookingId`, and the
   Firestore `ChatService` now uses `chats/{bookingId}/messages`.
5. **Review from My Bookings.** Completed bookings show a Review
   button there (or a "Reviewed" chip). One review per booking is
   enforced.

### Provider mode
6. **Registration saves the profile.** Everything typed (category,
   CNIC, experience, description, price list, shop) is saved as a
   pending `ProviderProfile`, becomes the session's own profile, and
   the dashboard shows the registered provider — Ahmed Khan only
   appears when you explicitly enter/switch as the demo barber. In
   live mode the profile is also written to Firestore.
7. **Customer requests reach the provider.** The provider dashboard
   shows a "New request from …" card for the real pending booking
   and an "Active job" card after acceptance. "Demo: Simulate
   Incoming Request" now creates a real booking from the demo
   customer, so it exercises the same path.
8. **Accept / reject / complete sync.** Incoming Request and Active
   Job screens operate on the real booking: accept (with ETA),
   reject, start journey, arrived, and complete with amount received
   all update the one booking the customer and admin see.
   **Earnings are calculated** from `amountPaid` on the provider's
   completed bookings; the hardcoded monthly revenue list is deleted.

### Admin mode
9. **Admin revenue total + chart.** The Admin Panel shows total
   revenue from completed bookings (all providers) and a 6-month
   `fl_chart` bar chart bucketed by completion month.
10. **Registered providers reach the admin queue** (see 6): they
    appear under Provider Approvals as pending; approving makes them
    appear in customer search.
11. **Admin login outside demo mode** (see next section).

### All modes
12. **Logout + role switch everywhere.** The account icon (top
    right) on Customer home, Provider dashboard, Pending Approval
    and Admin Panel offers **Switch role** (As Customer / As
    Provider: \<name\> / As Admin), **Reset demo data**, and
    **Logout**. Switching back to Customer restores the same
    customer identity and My Bookings list.

## How to log in as Admin (live Firebase)

Admin uses the same phone + OTP login as everyone. Two ways:

- **Preferred:** login once with the admin phone number, then in the
  Firebase Console set that user's document `users/{uid}.role` to
  `admin` (Firestore → users → your uid → role). From then on, OTP
  login and app restart route that number straight to the Admin
  Panel. The app reads the role from Firestore on splash and after
  OTP — this routing did not exist before.
- **Allowlist (optional):** add the admin number in +92 format to
  `AppConstants.adminPhones` in `lib/core/constants.dart`, e.g.
  `static const List<String> adminPhones = ['+923001234567'];`
  (replace with the real admin number; the list ships empty and
  contains no secret). An allowlisted number routes to Admin after
  OTP even before its Firestore document exists. Note Firestore
  rules still stop a user creating themselves as admin, so also set
  `role: admin` in the console once for full live access.

In demo mode, "As Admin" on the login screen and Switch role still
work as before.

## Exact end-to-end demo flow to test (one phone)

1. Login screen → **As Customer** (Ali Khan). Search **Barber** →
   Ahmed Khan → **Send Request** → write address → Send.
2. On the Waiting screen tap **"Switch to Ahmed Khan to accept"**
   (do not press back — back cancels, which is also worth testing
   once: provider becomes Available again and can be re-requested).
3. Provider dashboard shows **"New request from Ali Khan"** → tap →
   choose ETA → **Accept Request**.
4. Active Job: **Start Journey** → **I Have Arrived** → enter amount
   received (e.g. `2000`) → **Work Completed**.
5. Account icon → **Switch role → As Customer**. My Bookings shows
   the booking **Completed, Paid Rs. 2,000** → tap **Review** →
   submit.
6. Switch role → **As Provider: Ahmed Khan** → **Earnings**: total
   and chart include the Rs. 2,000. Switch role → **As Admin**:
   revenue total and chart include it too.
7. Close and reopen the app: you stay logged in as the last role.
8. Registration test: Logout → phone `03009999999` → OTP `123456` →
   name + **Provide a service** → fill registration → Send for Admin
   Approval. Switch role → **As Admin** → Provider Approvals: your
   profile is in the pending queue → **Approve**. Switch role →
   **As Provider: \<your name\>** → dashboard shows your name →
   turn **Available Now** on. Switch to Customer and search your
   category: you appear in results.

## Run commands (your PC)

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

New tests are in `test/app_state_fixes_test.dart` (waiting cancel,
booking filtering, per-booking chat, registration → admin queue,
accept/reject/complete sync, earnings/revenue, session restore,
role switch, logout).

## Verification done on the fix machine (25 Dec 2026)

- Flutter 3.50.4 / Dart 3.14.4 installed for checking.
- `flutter pub get` — OK (`shared_preferences` resolved to 2.5.6).
- `flutter analyze` — **No issues found.**
- `flutter test` — **All 22 tests passed** (9 existing + 13 new
  regression tests in `test/app_state_fixes_test.dart`). The new
  chat test caught a real bug — two bookings created in the same
  millisecond shared an id (and one chat) — ids are now unique.
- Not run on a phone/emulator here (no Android SDK/device on the
  fix machine), so please run the demo flow above on your phone.

## Honest limits

- This is still **demo/local data mode** until Firebase is
  configured (yellow banner). Session + demo data persist on the
  phone; live Firestore screens sync is Phase 2 work. Auth routing
  (including admin role from Firestore) is wired for live mode.
- Role switch is a single-phone demo/testing aid. In live use each
  person logs in on their own phone with their own number.
- CNIC photo upload to Firebase Storage still needs the owner's
  Firebase project (see README setup checklist).

## v4 add-on (25 Dec 2026): white-on-white buttons + tracking

- Button/chip colours are now pinned in `lib/core/theme.dart` for every
  state: enabled, disabled and selected. A disabled button previously
  kept white text on its pale background, and a selected chip could be
  white-on-white; both are fixed and covered by
  `test/button_contrast_test.dart` (25 tests total, analyze clean).
- Tracking today: DEMO simulation. On the Tracking screen a timer moves
  the provider marker towards the customer and counts the ETA down; the
  map is a placeholder because no Google Maps API key is configured yet
  (`AppConstants.googleMapsConfigured = false`).
- Real tracking (Phase 2, can be implemented): provider phone streams
  GPS (`LocationService.positionStream`, already written, every ~10 m)
  -> writes `providerLocation` to the booking in Firestore -> customer
  Tracking screen listens to that booking and moves the real Google Map
  marker. Needs: Firebase live mode on both phones, location permission,
  and a Google Maps API key. Background tracking while the provider app
  is closed is a further step.

## v5 add-on (25 Dec 2026): auto location, buttons, in-app directions, badge rules

1. **Send Request auto-detects GPS.** Opening Send Request now detects
   the customer's location automatically (`LocationService.currentPosition`
   -> `AppState.setUserLocation`) and shows a "Your location (automatic)"
   card: detecting / detected (coordinates + accuracy) / could not detect
   (fallback location + Refresh + Turn on location). The required typed
   address field is gone; "House / landmark" is optional only. The booking
   carries the detected `userLat/userLng`; distance and visiting charges
   recompute as soon as detection finishes. Send is disabled while
   detecting so a request never goes out with the wrong location.
2. **Simulate button visible.** The provider dashboard demo button is now
   explicitly amber background + dark ink text/icon
   (`demoSimulateButtonStyle`), centred, shortened to
   "Demo: Simulate Request" so it fits a narrow phone. It cannot render
   white-on-white.
3. **Directions / Call / Chat aligned.** New `CenteredActionButton` /
   `CenteredActionRow` (icon above label, both centred, equal height,
   dark text on white with border) used on Active Job, Tracking
   (Call/Chat) and the new Directions screen.
4. **Directions opens in-app navigation.** New
   `lib/screens/provider/directions_screen.dart`: map with customer pin,
   provider ("You") pin and a route line between them, distance + ETA,
   customer name/address, Call/Chat, Start Journey / I Have Arrived
   mirroring booking status, and a secondary "Open in Google Maps"
   button for external turn-by-turn. `MapPlaceholder` gained `showRoute`
   (dashed line on the placeholder, polyline on the real GoogleMap).
   Boundary: the in-app route is straight-line/demo until the Google
   Maps API key + Directions API are connected in real/live mode;
   external Google Maps gives real road navigation today. Real GPS live
   tracking is still NOT implemented, per Husnain's decision — it waits
   for real mode.
5. **Available / Busy / Offline rules** (also shown as a legend under the
   search filter chips):
   - **Available Now** = approved + availability switch ON (auto-expires
     after 4 hours) + online heartbeat fresh (<= 1 minute; heartbeat
     every 30 seconds) + not on a job + no pending request. Only these
     providers can receive a request.
   - **Busy** = on an accepted / on-the-way / arrived job, OR a request
     is waiting in its 3-minute accept window.
   - **Offline** = switch OFF or expired, heartbeat stale > 1 minute
     (app closed), or not approved / blocked.
   - "Online" alone only means the heartbeat is fresh; the availability
     switch must also be ON to be Available.

Verification: `flutter analyze` clean, `flutter test` all 29 passed
(4 new in `test/v5_feedback_test.dart`). Not run on a phone here.

## v6 add-on (25 Dec 2026): Online / Available / Busy / Offline

New provider status rules (priority Busy > Online > Available > Offline):

| Status | Colour | Rule | Can receive request? |
|---|---|---|---|
| Online | Green | Availability switch ON (not expired, 4h) + device has internet + provider is currently in the app (heartbeat fresh, <= 1 min) | Yes |
| Available | Blue | Switch ON + device has internet, but provider is NOT in the app (heartbeat stale) | Yes (push notification in real mode) |
| Busy | Orange | On a job (accepted / on the way / arrived) or a request is waiting (3-minute window) | No |
| Offline | Grey | Switch OFF/expired, OR no internet, OR not approved/blocked | No |

- In the app but no internet = Offline (unreachable).
- Search sorts Online, then Available, Busy, Offline. Filter chips:
  All / Online / Available / Busy. Legend under the chips explains
  all four.
- Provider dashboard switch is renamed "Availability" (so it is not
  confused with the Available status) and shows the current status
  with a one-line meaning plus internet state.
- Internet detection: new `connectivity_plus` dependency
  (`flutter pub get` required). Own provider's internet is checked
  when the dashboard opens, on every 30-second heartbeat, on
  connectivity change, and when toggling the switch; stored as
  `hasInternet` on the profile (Firestore writes include it too).
- Demo barbers show all four: Ahmed = Online, Bilal = Available
  (switch ON + internet, not in app), Usman = Busy, Imran = Offline
  (switch OFF). Restart keeps Bilal Available (stale heartbeat is
  preserved on purpose; only the 4-hour window is refreshed).

Boundary for real mode: a closed app cannot report live internet.
"Available" therefore means the switch was left ON within its
4-hour window and internet was on when last known; the request
reaches the provider by push notification. If his phone is actually
offline then, the request simply expires after 3 minutes and the
customer can pick another provider. In demo mode, other providers'
internet state is stored/simulated; only the signed-in provider
gets a real connectivity check.
