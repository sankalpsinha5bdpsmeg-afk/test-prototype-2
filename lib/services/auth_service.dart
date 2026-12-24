import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riodart/models/study_models.dart';

/// Replace the local registry with Firebase Auth / Supabase before Play release.
/// Live Google Sign-In also requires registering your signing SHA-1 in Google Cloud Console.
class AuthService {
  static const _accountsKey = 'rd_local_accounts_v1';
  static const _googleAccountsKey = 'rd_google_accounts_v1';

  static bool isValidEmail(String raw) {
    final v = raw.trim();
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
  }

  static String generateSixDigitCode() {
    final rng = Random.secure();
    final n = 100000 + rng.nextInt(900000);
    return n.toString();
  }

  // Lightweight local verifier digest (do not rely on this for cloud storage).
  static String _localDigest(String email, String password) {
    final input = '${email.trim().toLowerCase()}::$password::riodart_v2';
    int h = 0x811c9dc5;
    for (final b in utf8.encode(input)) {
      h ^= b;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }

  static Future<void> registerLocalAccount({
    required UserAccount account,
    String? password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    final Map<String, dynamic> map =
        raw != null ? Map<String, dynamic>.from(jsonDecode(raw) as Map) : {};
    final key = account.email.trim().toLowerCase();
    map[key] = {
      'account': account.toMap(),
      if (password != null && password.isNotEmpty)
        'pwHash': _localDigest(key, password),
    };
    await prefs.setString(_accountsKey, jsonEncode(map));

    if (account.authMethod == 'google') {
      final list = prefs.getStringList(_googleAccountsKey) ?? [];
      if (!list.contains(key)) {
        list.add(key);
        await prefs.setStringList(_googleAccountsKey, list);
      }
    }
  }

  static Future<List<String>> getSavedGoogleAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_googleAccountsKey) ?? [];
  }

  static Future<UserAccount?> getAccountByEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final key = email.trim().toLowerCase();
    final entry = map[key];
    if (entry is! Map) return null;
    return UserAccount.fromMap(
      Map<String, dynamic>.from(entry['account'] as Map),
    );
  }

  static Future<UserAccount?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final key = email.trim().toLowerCase();
    final entry = map[key];
    if (entry is! Map) return null;
    final storedHash = entry['pwHash'] as String?;
    if (storedHash == null || storedHash != _localDigest(key, password)) {
      return null;
    }
    return UserAccount.fromMap(
      Map<String, dynamic>.from(entry['account'] as Map),
    );
  }
}
