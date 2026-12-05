import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// What an account may do (plan section 6). In production the role is
/// set by an administrator on the server, never by the user.
enum UserRole { learner, parent, teacher, admin }

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.role = UserRole.learner,
  });

  final String uid;
  final String email;
  final String displayName;
  final UserRole role;

  bool get isTeacher => role == UserRole.teacher || role == UserRole.admin;
  bool get isAdmin => role == UserRole.admin;
  bool get isParent => role == UserRole.parent;

  Map<String, Object?> toJson() => {
    'uid': uid,
    'email': email,
    'displayName': displayName,
    'role': role.name,
  };

  factory AppUser.fromJson(Map<String, Object?> json) => AppUser(
    uid: json['uid']! as String,
    email: json['email']! as String,
    displayName: json['displayName']! as String,
    role: UserRole.values.asNameMap()[json['role']] ?? UserRole.learner,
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

  /// Development only: lets a tester try the parent, teacher and admin
  /// screens. The Firebase version reads the role from the server.
  Future<void> devSetRole(UserRole role);

  /// Deletes the account itself and signs out. The Firebase version calls
  /// a Cloud Function that also erases server-side data.
  Future<void> deleteAccount();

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
  static const _directoryKey = 'devAuth.directory';
  final SharedPreferences _prefs;
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final known = _directory[_uidFor(email)];
    return _save(
      email,
      known?['displayName'] as String? ?? email.split('@').first,
      UserRole.values.asNameMap()[known?['role']] ?? UserRole.learner,
    );
  }

  @override
  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
  }) => _save(
    email,
    displayName,
    // Re-registering a test account on this device keeps its role.
    UserRole.values.asNameMap()[_directory[_uidFor(email)]?['role']] ??
        UserRole.learner,
  );

  @override
  Future<void> devSetRole(UserRole role) async {
    final u = _user;
    if (u == null) return;
    await _save(u.email, u.displayName, role);
  }

  static String _uidFor(String email) =>
      'dev-${email.toLowerCase().hashCode.toUnsigned(32)}';

  /// Accounts created on this device, so signing in again keeps the
  /// name and role. Holds no passwords.
  Map<String, Map<String, Object?>> get _directory {
    final raw = _prefs.getString(_directoryKey);
    if (raw == null) return {};
    return {
      for (final e in (jsonDecode(raw) as Map<String, Object?>).entries)
        e.key: e.value! as Map<String, Object?>,
    };
  }

  Future<AppUser> _save(String email, String name, UserRole role) async {
    final user = AppUser(
      uid: _uidFor(email),
      email: email,
      displayName: name,
      role: role,
    );
    _user = user;
    final dir = _directory..[user.uid] = user.toJson();
    await _prefs.setString(_directoryKey, jsonEncode(dir));
    await _prefs.setString(_key, jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<void> deleteAccount() async {
    final u = _user;
    if (u == null) return;
    final dir = _directory..remove(u.uid);
    await _prefs.setString(_directoryKey, jsonEncode(dir));
    await signOut();
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _prefs.remove(_key);
  }

  @override
  Future<String?> idToken() async => null;
}
