import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Represents a registered local user account (password stored only as salted SHA-256).
class AuthAccount {
  final String userId;
  final String identifier; // normalized email or username
  final String displayName;
  final String salt;
  final String passwordHash;
  final String? pinHash;
  final DateTime createdAt;

  const AuthAccount({
    required this.userId,
    required this.identifier,
    required this.displayName,
    required this.salt,
    required this.passwordHash,
    this.pinHash,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'identifier': identifier,
        'displayName': displayName,
        'salt': salt,
        'passwordHash': passwordHash,
        'pinHash': pinHash,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AuthAccount.fromJson(Map<String, dynamic> json) => AuthAccount(
        userId: json['userId'] ?? '',
        identifier: json['identifier'] ?? '',
        displayName: json['displayName'] ?? '',
        salt: json['salt'] ?? '',
        passwordHash: json['passwordHash'] ?? '',
        pinHash: json['pinHash'],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
      );

  AuthAccount copyWith({
    String? displayName,
    String? passwordHash,
    String? pinHash,
    bool clearPin = false,
  }) =>
      AuthAccount(
        userId: userId,
        identifier: identifier,
        displayName: displayName ?? this.displayName,
        salt: salt,
        passwordHash: passwordHash ?? this.passwordHash,
        pinHash: clearPin ? null : (pinHash ?? this.pinHash),
        createdAt: createdAt,
      );
}

/// Result of an auth operation.
class AuthResult {
  final bool success;
  final String? error;
  final AuthAccount? account;

  const AuthResult({required this.success, this.error, this.account});
}

/// Secure local authentication & user-scoped storage key helper.
class AuthService {
  static const String _accountsKey = 'glow_auth_accounts_v1';
  static const String _activeUserKey = 'glow_active_user_id_v1';

  /// Build a user-scoped SharedPreferences key so multiple accounts stay isolated.
  static String scopedKey(String userId, String baseKey) => 'u_${userId}_$baseKey';

  static String _randomSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashSecret(String secret, String salt) {
    final bytes = utf8.encode('$salt:$secret');
    return sha256.convert(bytes).toString();
  }

  static String _normalize(String identifier) =>
      identifier.trim().toLowerCase();

  static Future<List<AuthAccount>> _loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => AuthAccount.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _saveAccounts(List<AuthAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _accountsKey,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
  }

  static Future<String?> getActiveUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeUserKey);
  }

  static Future<AuthAccount?> getActiveAccount() async {
    final activeId = await getActiveUserId();
    if (activeId == null || activeId.isEmpty) return null;
    final accounts = await _loadAccounts();
    for (final a in accounts) {
      if (a.userId == activeId) return a;
    }
    return null;
  }

  /// Register a new user with salted SHA-256 password hash.
  static Future<AuthResult> register({
    required String name,
    required String identifier,
    required String password,
  }) async {
    final norm = _normalize(identifier);
    if (name.trim().isEmpty) {
      return const AuthResult(success: false, error: 'Please enter your name.');
    }
    if (norm.length < 3) {
      return const AuthResult(
        success: false,
        error: 'Email or username must be at least 3 characters.',
      );
    }
    if (password.length < 6) {
      return const AuthResult(
        success: false,
        error: 'Password must be at least 6 characters.',
      );
    }

    final accounts = await _loadAccounts();
    if (accounts.any((a) => a.identifier == norm)) {
      return const AuthResult(
        success: false,
        error: 'An account with this email/username already exists. Please log in.',
      );
    }

    final salt = _randomSalt();
    final userId =
        '${DateTime.now().millisecondsSinceEpoch}_${Random.secure().nextInt(9999)}';
    final account = AuthAccount(
      userId: userId,
      identifier: norm,
      displayName: name.trim(),
      salt: salt,
      passwordHash: _hashSecret(password, salt),
      createdAt: DateTime.now(),
    );

    accounts.add(account);
    await _saveAccounts(accounts);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeUserKey, userId);

    return AuthResult(success: true, account: account);
  }

  /// Authenticate an existing user.
  static Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final norm = _normalize(identifier);
    final accounts = await _loadAccounts();
    AuthAccount? match;
    for (final a in accounts) {
      if (a.identifier == norm) {
        match = a;
        break;
      }
    }
    if (match == null) {
      return const AuthResult(
        success: false,
        error: 'No account found for that email/username.',
      );
    }
    final expected = _hashSecret(password, match.salt);
    if (expected != match.passwordHash) {
      return const AuthResult(
        success: false,
        error: 'Incorrect password. Please try again.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeUserKey, match.userId);
    return AuthResult(success: true, account: match);
  }

  /// Migrate legacy single-user profile (pre-auth) if present on device.
  static Future<AuthAccount?> migrateLegacyIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final activeId = prefs.getString(_activeUserKey);
    if (activeId != null) return getActiveAccount();

    final legacyProfileJson = prefs.getString('userProfile');
    final accounts = await _loadAccounts();
    if (legacyProfileJson != null && accounts.isEmpty) {
      final map = jsonDecode(legacyProfileJson) as Map<String, dynamic>;
      final name = (map['name'] ?? 'Glow User').toString();
      final userId = 'legacy_${DateTime.now().millisecondsSinceEpoch}';
      final salt = _randomSalt();
      final account = AuthAccount(
        userId: userId,
        identifier: 'local_user',
        displayName: name,
        salt: salt,
        passwordHash: _hashSecret('glowcycle', salt),
        createdAt: DateTime.now(),
      );
      accounts.add(account);
      await _saveAccounts(accounts);
      await prefs.setString(_activeUserKey, userId);

      // Copy legacy keys to user-scoped keys
      for (final legacyKey in [
        'userProfile',
        'isOnboarded',
        'periodEntries',
        'weightEntries',
        'mood_entries',
        'water_goal',
      ]) {
        final v = prefs.get(legacyKey);
        if (v is String) {
          await prefs.setString(scopedKey(userId, legacyKey), v);
        } else if (v is bool) {
          await prefs.setBool(scopedKey(userId, legacyKey), v);
        } else if (v is int) {
          await prefs.setInt(scopedKey(userId, legacyKey), v);
        }
      }
      return account;
    }
    return null;
  }

  /// Set or clear an optional 4-digit privacy lock PIN for the active account.
  static Future<void> setAppPin(String userId, String? pin) async {
    final accounts = await _loadAccounts();
    final idx = accounts.indexWhere((a) => a.userId == userId);
    if (idx == -1) return;
    final acc = accounts[idx];
    if (pin == null || pin.isEmpty) {
      accounts[idx] = acc.copyWith(clearPin: true);
    } else {
      accounts[idx] = acc.copyWith(pinHash: _hashSecret(pin, acc.salt));
    }
    await _saveAccounts(accounts);
  }

  static Future<bool> verifyAppPin(String userId, String pin) async {
    final accounts = await _loadAccounts();
    for (final a in accounts) {
      if (a.userId == userId && a.pinHash != null) {
        return _hashSecret(pin, a.salt) == a.pinHash;
      }
    }
    return true;
  }

  /// Log out without deleting user data.
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeUserKey);
  }

  /// Permanently delete the user's account and all user-scoped health records.
  static Future<void> deleteAccountAndData(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = 'u_${userId}_';
    final keysToRemove =
        prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
    for (final k in keysToRemove) {
      await prefs.remove(k);
    }
    final accounts = await _loadAccounts();
    accounts.removeWhere((a) => a.userId == userId);
    await _saveAccounts(accounts);
    if (prefs.getString(_activeUserKey) == userId) {
      await prefs.remove(_activeUserKey);
    }
  }
}
