import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage();

  // ── Keys ───────────────────────────────────────────────────────────────────
  static const _keyToken = 'jwt_token';
  static const _keyRole = 'user_role';
  static const _keyId = 'user_id';
  static const _keyName = 'user_name';
  static const _keyForcePasswordChange = 'force_password_change';

  // ── Token ──────────────────────────────────────────────────────────────────
  Future<void> saveToken(String token) =>
      _storage.write(key: _keyToken, value: token);

  Future<String?> getToken() => _storage.read(key: _keyToken);

  Future<void> deleteToken() => _storage.delete(key: _keyToken);

  // ── Role ───────────────────────────────────────────────────────────────────
  Future<void> saveRole(String role) =>
      _storage.write(key: _keyRole, value: role);

  Future<String?> getRole() => _storage.read(key: _keyRole);

   Future<void> saveProfilePhoto(String photoUrl) =>
      _storage.write(key: 'profile_photo', value: photoUrl);

  Future<String?> getProfilePhoto() => _storage.read(key: 'profile_photo');
  // ── User meta ──────────────────────────────────────────────────────────────
  Future<void> saveUser({
    required String id,
    required String name,
    required bool forcePasswordChange,
  }) async {
    await Future.wait([
      _storage.write(key: _keyId, value: id),
      _storage.write(key: _keyName, value: name),
      _storage.write(
        key: _keyForcePasswordChange,
        value: forcePasswordChange.toString(),
      ),
    ]);
  }

  Future<String?> getUserId() => _storage.read(key: _keyId);

  Future<String?> getUserName() => _storage.read(key: _keyName);

  Future<bool?> getForcePasswordChange() async {
    final val = await _storage.read(key: _keyForcePasswordChange);
    if (val == null) return null;
    return val == 'true';
  }

  // ── Clear all ─────────────────────────────────────────────────────────────
  Future<void> clearAll() => _storage.deleteAll();
}