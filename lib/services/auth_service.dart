import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../interceptor/storage/secure_storage.dart';
import '../models/user_model.dart';

class AuthService {
  final Dio _dio = DioClient.instance;
  final SecureStorage _storage = SecureStorage();

  // ── Login ──────────────────────────────────────────────────────────────────
  Future<UserModel> login(String email, String password) async {
    final response = await _dio.post(
      ApiConstants.login,
      data: {'email': email, 'password': password},
    );

    final data = response.data as Map<String, dynamic>;

    final token          = data['token'] as String;           // ✅ fixed
    final forceChange    = data['force_password_change'] == true;
    final user           = UserModel.fromJson(
      data['user'] as Map<String, dynamic>,
    ).copyWith(forcePasswordChange: forceChange);

    await Future.wait([
      _storage.saveToken(token),
      _storage.saveRole(user.role),
      _storage.saveUser(
        id:                  user.id.toString(),
        name:                user.name,
        forcePasswordChange: forceChange,
      ),
    ]);

    return user;
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    try {
      await _dio.post(ApiConstants.logout);
    } catch (_) {
      // Proceed even if server call fails
    } finally {
      await _storage.clearAll();
    }
  }

  // ── Current user ───────────────────────────────────────────────────────────
  Future<UserModel> getMe() async {
    final response = await _dio.get(ApiConstants.me);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ── Profile ────────────────────────────────────────────────────────────────
  Future<UserModel> getProfile() async {
    final response = await _dio.get(ApiConstants.profile);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ── Change password ────────────────────────────────────────────────────────
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final response = await _dio.post(
      ApiConstants.changePassword,
      data: {
        'current_password':          currentPassword,
        'new_password':              newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      },
    );

    final data = response.data as Map<String, dynamic>;

    // ✅ fixed — backend returns 'token' not 'access_token'
    if (data['token'] != null) {
      await _storage.saveToken(data['token'] as String);
    }

    // Clear force_password_change flag
    final id   = await _storage.getUserId()   ?? '';
    final name = await _storage.getUserName() ?? '';
    await _storage.saveUser(
      id:                  id,
      name:                name,
      forcePasswordChange: false,
    );
  }

  // ── Upload profile photo ───────────────────────────────────────────────────
  Future<UserModel> uploadPhoto(String filePath) async {
    final formData = FormData.fromMap({
      'photo': await MultipartFile.fromFile(filePath),
    });

    final response = await _dio.post(
      ApiConstants.updatePhoto,
      data: formData,
    );

    // Backend returns { message, profile_photo } not a full user object
    // so we fetch fresh profile after upload
    return getProfile();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Future<bool> get isLoggedIn async => (await _storage.getToken()) != null;

  Future<String?> get role => _storage.getRole();

  Future<bool> get mustChangePassword async =>
      (await _storage.getForcePasswordChange()) == true;
}