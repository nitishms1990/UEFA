import 'package:flutter/material.dart';

import '../models/user_profile.dart';

class UserProvider extends ChangeNotifier {
  UserProfile? _user;

  UserProfile? get user => _user;
  bool get isLoggedIn => _user != null;

  void setUser(UserProfile profile) {
    _user = profile;
    notifyListeners();
  }

  void clear() {
    _user = null;
    notifyListeners();
  }
}
