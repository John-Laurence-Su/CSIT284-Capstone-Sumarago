import 'package:firebase_core/firebase_core.dart';

import 'package:capstone_sumarago/repositories/library_repository.dart';

/// Turns any error into a short message that is safe to show in the UI.
String errorText(Object e) {
  if (e is LibraryException) return e.message;
  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Check your Firestore security rules.';
      case 'unavailable':
        return 'Cannot reach Firebase. Check your internet connection.';
      case 'not-found':
        return 'That record no longer exists.';
      default:
        return e.message ?? e.code;
    }
  }
  return 'Something went wrong: $e';
}
