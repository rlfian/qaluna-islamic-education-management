import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Offline-first salted SHA-256 PIN & role credential manager.
/// Stores only salted hashes in SharedPreferences — never plaintext PINs.
class AuthService {
  static const _kepalaPinKey = 'qaluna_kepala_pin_v1';
  static const _mentorCodeKey = 'qaluna_mentor_code_v1';
  static const _ustadzPrefix = 'qaluna_ustadz_pin_v1_';
  static const _savedSessionKey = 'qaluna_saved_session_v1';

  static Future<void> saveSessionJson(Map<String, dynamic> sessionMap) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedSessionKey, jsonEncode(sessionMap));
  }

  static Future<Map<String, dynamic>?> loadSavedSessionJson() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedSessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedSessionKey);
  }

  static const _memberDeviceKey = 'qaluna_cloud_member_device_v1';

  /// True when this device joined a TPQ as Ustadz / Wali via the cloud
  /// (it mirrors data and must not offer the Kepala portal).
  static Future<bool> isCloudMemberDevice() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_memberDeviceKey) ?? false;
  }

  static Future<void> setCloudMemberDevice(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_memberDeviceKey, value);
  }

  static String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  static String _randomSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static Future<bool> hasKepalaPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_kepalaPinKey);
  }

  static Future<void> setKepalaPin(String pin) async {
    final clean = pin.trim();
    if (clean.length < 4 || clean.length > 6) {
      throw ArgumentError('PIN Kepala harus 4-6 digit');
    }
    final prefs = await SharedPreferences.getInstance();
    final salt = _randomSalt();
    final hash = _hashPin(clean, salt);
    await prefs.setString(_kepalaPinKey, '$salt|$hash');
  }

  static Future<bool> verifyKepalaPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_kepalaPinKey);
    if (stored == null) return false;
    final parts = stored.split('|');
    if (parts.length != 2) return false;
    return _hashPin(pin.trim(), parts[0]) == parts[1];
  }

  static Future<void> setUstadzPin(String ustadzUuid, String pin) async {
    final clean = pin.trim();
    if (clean.length < 4 || clean.length > 6) {
      throw ArgumentError('PIN Ustadz harus 4-6 digit');
    }
    final prefs = await SharedPreferences.getInstance();
    final salt = _randomSalt();
    final hash = _hashPin(clean, salt);
    await prefs.setString('$_ustadzPrefix$ustadzUuid', '$salt|$hash');
  }

  static Future<bool> hasUstadzPin(String ustadzUuid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('$_ustadzPrefix$ustadzUuid');
  }

  static Future<bool> verifyUstadzPin(String ustadzUuid, String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('$_ustadzPrefix$ustadzUuid');
    if (stored == null) return false;
    final parts = stored.split('|');
    if (parts.length != 2) return false;
    return _hashPin(pin.trim(), parts[0]) == parts[1];
  }

  static Future<void> setMentorAccessCode(String code) async {
    final clean = code.trim();
    if (clean.length < 4) {
      throw ArgumentError('Kode akses mentor minimal 4 karakter');
    }
    final prefs = await SharedPreferences.getInstance();
    final salt = _randomSalt();
    final hash = _hashPin(clean, salt);
    await prefs.setString(_mentorCodeKey, '$salt|$hash');
  }

  static Future<bool> hasMentorAccessCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_mentorCodeKey);
  }

  static Future<bool> verifyMentorAccessCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_mentorCodeKey);
    if (stored == null) return true; // Roster-only mentor device without code lock
    final parts = stored.split('|');
    if (parts.length != 2) return false;
    return _hashPin(code.trim(), parts[0]) == parts[1];
  }

  static Future<bool> authenticateWithBiometrics() async {
    try {
      final auth = LocalAuthentication();
      final supported = await auth.isDeviceSupported();
      if (!supported) return false;
      return await auth.authenticate(
        localizedReason: 'Masuk ke akun Kepala TPQ QALUNA',
        options: const AuthenticationOptions(biometricOnly: false),
      );
    } catch (_) {
      return false;
    }
  }
}
