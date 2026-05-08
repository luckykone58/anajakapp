import 'package:flutter/foundation.dart';

/// Holds auth state for router redirect. Updated on restore, login, logout.
/// null = not yet determined (loading), true = logged in, false = not logged in.
class AuthStateNotifier extends ChangeNotifier {
  bool? _isLoggedIn;

  bool? get isLoggedIn => _isLoggedIn;

  void setLoggedIn(bool value) {
    if (_isLoggedIn == value) return;
    _isLoggedIn = value;
    notifyListeners();
  }
}
