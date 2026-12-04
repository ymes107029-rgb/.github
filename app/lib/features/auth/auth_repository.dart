import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  final String uid;
  final String email;
  final String displayName;

  Map<String, Object?> toJson() => {
    'uid': uid,
    'email': email,
    'displayName': displayName,
  };

  factory AppUser.fromJson(Map<String, Object?> json) => AppUser(
    uid: json['uid']! as String,
    email: json['email']! as String,
    displayName: json['displayName']! as String,
  );
}

class AuthException implements Exception {
  const AuthException(this.code);
  final String code;
}

/// Boundary between the UI and the identity provider.
///
/// The production implementation will wrap Firebase Authentication
/// (email, Google and Apple sign-in) once a Firebase project exists;
/// see docs/DEVELOPMENT.md. Passwords are never stored by the app.
abstract interface class AuthRepository {
  AppUser? get currentUser;
  Future<AppUser> signIn({required String email, required String password});
  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  });
  Future<void> signOut();

  /// Token proving who is signed in, for calling the backend.
  /// Null when there is no real identity provider.
  Future<String?> idToken();
}

/// Development stand-in used until Firebase is configured.
///
/// It keeps only the signed-in profile (no password) on the device and
/// accepts any well-formed credentials. Never ship this to users.
class DevAuthRepository implements AuthRepository {
  DevAuthRepository(this._prefs) {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      _user = AppUser.fromJson(jsonDecode(raw) as Map<String, Object?>);
    }
  }

  static const _key = 'devAuth.user';
  final SharedPreferences _prefs;
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _save(email, email.split('@').first);

  @override
  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  }) => _save(email, displayName);

  Future<AppUser> _save(String email, String name) async {
    final user = AppUser(
      uid: 'dev-${email.toLowerCase().hashCode.toUnsigned(32)}',
      email: email,
      displayName: name,
    );
    _user = user;
    await _prefs.setString(_key, jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _prefs.remove(_key);
  }

  @override
  Future<String?> idToken() async => null;
}
