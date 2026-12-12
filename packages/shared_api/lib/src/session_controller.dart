import 'package:flutter/foundation.dart';
import 'package:shared_models/shared_models.dart';

class SessionController extends ChangeNotifier {
  AuthSession? _session;

  AuthSession? get session => _session;
  UserProfile? get user => _session?.user;
  bool get isAuthenticated => _session != null;
  String? get accessToken => _session?.accessToken;
  String? get refreshToken => _session?.refreshToken;

  void setSession(AuthSession session) {
    _session = session;
    notifyListeners();
  }

  void updateUser(UserProfile user) {
    if (_session == null) return;
    _session = AuthSession(
      accessToken: _session!.accessToken,
      refreshToken: _session!.refreshToken,
      tokenType: _session!.tokenType,
      user: user,
    );
    notifyListeners();
  }

  void clear() {
    _session = null;
    notifyListeners();
  }
}
