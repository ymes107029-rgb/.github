import 'package:material_ui/material_ui.dart';

import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repo);

  final AuthRepository _repo;
  bool _busy = false;

  AppUser? get user => _repo.currentUser;
  bool get isSignedIn => user != null;
  bool get busy => _busy;

  Future<void> signIn(String email, String password) =>
      _run(() => _repo.signIn(email: email, password: password));

  Future<void> register(String email, String password, String name) => _run(
    () => _repo.register(email: email, password: password, displayName: name),
  );

  Future<void> signOut() => _run(_repo.signOut);

  Future<void> devSetRole(UserRole role) => _run(() => _repo.devSetRole(role));

  Future<void> deleteAccount() => _run(_repo.deleteAccount);

  Future<String?> idToken() => _repo.idToken();

  Future<void> _run(Future<Object?> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
