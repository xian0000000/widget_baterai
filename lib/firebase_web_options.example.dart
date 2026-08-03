import 'package:firebase_core/firebase_core.dart';

/// Firebase Web app config — get this from:
/// Firebase Console > Project Settings > Your apps > Add app > Web (</>),
/// then paste the values from the generated `firebaseConfig` object here.
///
/// Copy this file to `firebase_web_options.dart` (same folder) and fill in
/// your own project's values. `firebase_web_options.dart` is gitignored
/// because it contains your project's real Firebase keys.
const webFirebaseOptions = FirebaseOptions(
  apiKey: 'TODO_FROM_FIREBASE_CONSOLE',
  appId: 'TODO_FROM_FIREBASE_CONSOLE',
  messagingSenderId: 'TODO_FROM_FIREBASE_CONSOLE',
  projectId: 'TODO_FROM_FIREBASE_CONSOLE',
  databaseURL: 'https://YOUR_PROJECT-default-rtdb.REGION.firebasedatabase.app',
  storageBucket: 'TODO_FROM_FIREBASE_CONSOLE',
);
