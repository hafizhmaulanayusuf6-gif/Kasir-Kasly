import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/constants/env_config.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
    this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
  final DateTime? expiresAt;

  bool get isExpired {
    final exp = expiresAt;
    if (exp == null) return false;
    return DateTime.now().isAfter(exp.subtract(const Duration(seconds: 60)));
  }
}

class SignUpResult {
  const SignUpResult({
    this.session,
    required this.requiresEmailConfirmation,
  });

  final AuthSession? session;
  final bool requiresEmailConfirmation;
}

abstract class AuthRemoteSource {
  Future<AuthSession?> readStoredSession();
  Future<AuthSession> signInWithPassword({
    required String email,
    required String password,
  });
  Future<SignUpResult> signUpWithPassword({
    required String email,
    required String password,
  });
  Future<AuthSession?> refreshSessionIfNeeded();
  Future<void> signOut();
}

class SupabaseAuthRemoteSource implements AuthRemoteSource {
  SupabaseAuthRemoteSource({
    FlutterSecureStorage? storage,
    Dio? dio,
    String? supabaseUrl,
    String? supabaseAnonKey,
  })  : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
              ),
            ),
        _supabaseUrl = _normalizeUrl(supabaseUrl ?? EnvConfig.supabaseUrl),
        _supabaseAnonKey = (supabaseAnonKey ?? EnvConfig.supabaseAnonKey).trim();

  static const _kAccessToken = 'kasly_access_token';
  static const _kRefreshToken = 'kasly_refresh_token';
  static const _kUserId = 'kasly_user_id';
  static const _kUserEmail = 'kasly_user_email';
  static const _kExpiresAt = 'kasly_expires_at';

  final FlutterSecureStorage _storage;
  final Dio _dio;
  final String _supabaseUrl;
  final String _supabaseAnonKey;

  static String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  void _ensureConfigured() {
    if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
      throw StateError(
        'Konfigurasi Supabase belum diisi (--dart-define=SUPABASE_URL & SUPABASE_ANON_KEY).',
      );
    }
  }

  @override
  Future<AuthSession?> readStoredSession() async {
    final accessToken = await _storage.read(key: _kAccessToken);
    final refreshToken = await _storage.read(key: _kRefreshToken);
    final userId = await _storage.read(key: _kUserId);
    final email = await _storage.read(key: _kUserEmail);
    final expiresRaw = await _storage.read(key: _kExpiresAt);

    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        userId == null ||
        email == null) {
      return null;
    }

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
      email: email,
      expiresAt: expiresRaw == null ? null : DateTime.tryParse(expiresRaw),
    );
  }

  @override
  Future<AuthSession> signInWithPassword({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    final response = await _dio.post<Map<String, dynamic>>(
      '$_supabaseUrl/auth/v1/token?grant_type=password',
      data: {'email': email.trim(), 'password': password},
      options: Options(
        headers: {
          'apikey': _supabaseAnonKey,
          'Content-Type': 'application/json',
        },
      ),
    );

    final session = await _parseAndStoreSession(response.data ?? const {});
    return session;
  }

  @override
  Future<SignUpResult> signUpWithPassword({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    final response = await _dio.post<Map<String, dynamic>>(
      '$_supabaseUrl/auth/v1/signup',
      data: {'email': email.trim(), 'password': password},
      options: Options(
        headers: {
          'apikey': _supabaseAnonKey,
          'Content-Type': 'application/json',
        },
      ),
    );

    final data = response.data ?? const <String, dynamic>{};
    if (data['access_token'] is String && data['refresh_token'] is String) {
      final session = await _parseAndStoreSession(data);
      return SignUpResult(
        session: session,
        requiresEmailConfirmation: false,
      );
    }

    // Supabase returns user object without tokens when email confirmation is enabled.
    return const SignUpResult(requiresEmailConfirmation: true);
  }

  @override
  Future<AuthSession?> refreshSessionIfNeeded() async {
    final existing = await readStoredSession();
    if (existing == null) return null;
    if (!existing.isExpired) return existing;
    if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) return existing;

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_supabaseUrl/auth/v1/token?grant_type=refresh_token',
        data: {'refresh_token': existing.refreshToken},
        options: Options(
          headers: {
            'apikey': _supabaseAnonKey,
            'Content-Type': 'application/json',
          },
        ),
      );
      return await _parseAndStoreSession(response.data ?? const {});
    } catch (_) {
      // Keep stored session when offline/transiently unreachable.
      return existing;
    }
  }

  @override
  Future<void> signOut() async {
    await Future.wait([
      _storage.delete(key: _kAccessToken),
      _storage.delete(key: _kRefreshToken),
      _storage.delete(key: _kUserId),
      _storage.delete(key: _kUserEmail),
      _storage.delete(key: _kExpiresAt),
    ]);
  }

  Future<AuthSession> _parseAndStoreSession(Map<String, dynamic> data) async {
    final accessToken = data['access_token'] as String?;
    final refreshToken = data['refresh_token'] as String?;
    final user = data['user'] as Map<String, dynamic>?;
    final userId = user?['id'] as String?;
    final email = user?['email'] as String?;
    final expiresIn = (data['expires_in'] as num?)?.toInt();

    if (accessToken == null ||
        refreshToken == null ||
        userId == null ||
        email == null) {
      throw StateError('Respon login Supabase tidak lengkap.');
    }

    final expiresAt = expiresIn == null
        ? null
        : DateTime.now().add(Duration(seconds: expiresIn));

    await Future.wait([
      _storage.write(key: _kAccessToken, value: accessToken),
      _storage.write(key: _kRefreshToken, value: refreshToken),
      _storage.write(key: _kUserId, value: userId),
      _storage.write(key: _kUserEmail, value: email),
      if (expiresAt != null)
        _storage.write(key: _kExpiresAt, value: expiresAt.toIso8601String()),
    ]);

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
      email: email,
      expiresAt: expiresAt,
    );
  }
}
