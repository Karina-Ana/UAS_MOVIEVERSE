import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'favorites_store.dart';

class UserAccount {
  final String username;
  final String email;
  final String password;
  final String? avatarData;

  const UserAccount({
    required this.username,
    required this.email,
    required this.password,
    this.avatarData,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'email': email,
        'password': password,
        'avatarData': avatarData,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
        username: json['username'] as String? ?? 'Movieverse User',
        email: json['email'] as String? ?? '',
        password: json['password'] as String? ?? '',
        avatarData: json['avatarData'] as String?,
      );
}

class UserAuthStore extends ChangeNotifier {
  static final UserAuthStore instance = UserAuthStore._();
  UserAuthStore._();

  static const String _isLoggedInKey = 'movieverse_is_logged_in';
  static const String _usersKey = 'movieverse_registered_users_list';
  static const String _currentUserEmailKey = 'movieverse_current_user_email';

  bool _isInitialized = false;
  bool _isLoggedIn = false;
  UserAccount? _currentUser;
  List<UserAccount> _users = [];

  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _isLoggedIn;
  UserAccount? get currentUser => _currentUser;

  Future<void> init() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;

    final usersJson = prefs.getStringList(_usersKey) ?? [];
    _users = usersJson
        .map((str) {
          try {
            return UserAccount.fromJson(jsonDecode(str) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<UserAccount>()
        .toList();

    // Default demo user if list empty
    if (_users.isEmpty) {
      const defaultUser = UserAccount(
        username: 'Movieverse User',
        email: 'user@movieverse.com',
        password: 'password123',
      );
      _users.add(defaultUser);
      await _saveUsersList(prefs);
    }

    if (_isLoggedIn) {
      final currentEmail = prefs.getString(_currentUserEmailKey) ?? '';
      _currentUser = _users.firstWhere(
        (u) => u.email.toLowerCase() == currentEmail.toLowerCase(),
        orElse: () => _users.first,
      );
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _saveUsersList(SharedPreferences prefs) async {
    final list = _users.map((u) => jsonEncode(u.toJson())).toList();
    await prefs.setStringList(_usersKey, list);
  }

  Future<String?> register({
    required String username,
    required String email,
    required String password,
  }) async {
    await init();
    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = username.trim();
    if (_users.any((u) => u.email.toLowerCase() == cleanEmail)) {
      return 'Email is already registered. Please use another email.';
    }
    final newUser = UserAccount(
      username: cleanUsername,
      email: cleanEmail,
      password: password,
    );
    _users.add(newUser);
    _currentUser = newUser;
    _isLoggedIn = true;

    final prefs = await SharedPreferences.getInstance();
    await _saveUsersList(prefs);
    await prefs.setBool(_isLoggedInKey, true);
    await prefs.setString(_currentUserEmailKey, cleanEmail);
    await FavoritesStore.instance.refresh();
    notifyListeners();
    return null;
  }

  Future<String?> login({
    required String emailOrUsername,
    required String password,
  }) async {
    await init();
    final query = emailOrUsername.trim().toLowerCase();
    UserAccount? matchUser;
    for (final u in _users) {
      if ((u.email.toLowerCase() == query || u.username.toLowerCase() == query) &&
          u.password == password) {
        matchUser = u;
        break;
      }
    }
    if (matchUser == null) {
      return 'Incorrect Email/Username or password.';
    }
    _currentUser = matchUser;
    _isLoggedIn = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, true);
    await prefs.setString(_currentUserEmailKey, matchUser.email);
    await FavoritesStore.instance.refresh();
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, false);
    await prefs.remove(_currentUserEmailKey);
    await FavoritesStore.instance.refresh();
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String newUsername,
    String? newAvatarData,
  }) async {
    if (_currentUser == null) return 'User not found.';
    final cleanUsername = newUsername.trim();
    if (cleanUsername.isEmpty) return 'Name cannot be empty.';

    final index = _users.indexWhere((u) => u.email == _currentUser!.email);
    if (index == -1) return 'User not found.';

    final updated = UserAccount(
      username: cleanUsername,
      email: _currentUser!.email,
      password: _currentUser!.password,
      avatarData: newAvatarData ?? _currentUser!.avatarData,
    );

    _users[index] = updated;
    _currentUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await _saveUsersList(prefs);

    notifyListeners();
    return null;
  }

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) return 'User not found.';
    if (_currentUser!.password != oldPassword) {
      return 'Incorrect old password.';
    }
    if (newPassword.length < 6) {
      return 'New password must be at least 6 characters.';
    }

    final index = _users.indexWhere((u) => u.email == _currentUser!.email);
    if (index == -1) return 'User not found.';

    final updated = UserAccount(
      username: _currentUser!.username,
      email: _currentUser!.email,
      password: newPassword,
      avatarData: _currentUser!.avatarData,
    );

    _users[index] = updated;
    _currentUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await _saveUsersList(prefs);

    notifyListeners();
    return null;
  }
}
