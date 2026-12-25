# Seed data

`seed_data.json` contains the 8 service categories and 2 sample
Abbottabad providers.

How to use:
1. In Firebase Console -> Firestore Database, create collection
   `services` and add one document per category using the keys
   (`barber`, `plumber`, ...) as document IDs.
2. Sample providers are only for demo/testing. Real providers register
   in the app with CNIC and are approved by Admin, so do not rely on
   fake provider documents for the final demo if real registrations exist.
3. The app also ships the same sample data in
   `lib/services/demo_data.dart` for demo mode without Firebase.
