import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers who is using the app. There is no password or verification:
/// the user just types a name and an ID and goes straight in.
class SessionService extends ChangeNotifier {
  /// Normal app use: loads and saves the user on the device.
  SessionService() : persist = true;

  /// Already signed in and never touches storage. Used by tests.
  SessionService.signedIn({required String name, required String memberId})
      : persist = false,
        _name = name,
        _memberId = memberId.toUpperCase(),
        _loaded = true;

  final bool persist;

  String? _name;
  String? _memberId;
  bool _loaded = false;

  static const _nameKey = 'session_name';
  static const _idKey = 'session_member_id';

  bool get loaded => _loaded;
  bool get isSignedIn => _name != null && _memberId != null;
  String? get name => _name;
  String? get memberId => _memberId;

  /// Reads the remembered user (if any). Call once at startup.
  Future<void> load() async {
    if (persist) {
      try {
        final prefs = await SharedPreferences.getInstance();
        _name = prefs.getString(_nameKey);
        _memberId = prefs.getString(_idKey);
      } catch (_) {
        // If storage is unavailable the user simply signs in again.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// Accepts any non-empty name and ID. No checking against a server.
  Future<void> signIn(String name, String memberId) async {
    _name = name.trim();
    _memberId = memberId.trim().toUpperCase();
    notifyListeners();
    if (persist) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_nameKey, _name!);
        await prefs.setString(_idKey, _memberId!);
      } catch (_) {}
    }
  }

  Future<void> signOut() async {
    _name = null;
    _memberId = null;
    notifyListeners();
    if (persist) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_nameKey);
        await prefs.remove(_idKey);
      } catch (_) {}
    }
  }
}
