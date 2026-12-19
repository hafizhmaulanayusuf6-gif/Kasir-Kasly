import 'package:dio/dio.dart';

String friendlyErrorMessage(Object error) {
  if (error is StateError) return error.message;
  if (error is DioException) return _formatDioError(error);
  return 'Terjadi kesalahan. Silakan coba lagi.';
}

String _formatDioError(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return 'Koneksi internet bermasalah. Coba lagi.';
    case DioExceptionType.cancel:
      return 'Permintaan dibatalkan.';
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode;
      final data = error.response?.data;
      if (data is Map) {
        final code = (data['error_code'] ?? data['code'] ?? '').toString();
        final msg = (data['msg'] ?? data['message'] ?? data['error'] ?? '')
            .toString()
            .toLowerCase();

        if (code == 'invalid_credentials' ||
            msg.contains('invalid login credentials')) {
          return 'Email atau kata sandi salah.';
        }
        if (code == 'email_not_confirmed' ||
            msg.contains('email not confirmed')) {
          return 'Email belum dikonfirmasi. Cek kotak masuk Anda.';
        }
        if (code == 'user_already_exists' ||
            code == 'email_exists' ||
            msg.contains('already registered')) {
          return 'Email sudah terdaftar. Silakan masuk.';
        }
        if (code == 'email_provider_disabled' || code == 'signup_disabled') {
          return 'Login/daftar email sedang dimatikan di server.';
        }
        if (code == 'weak_password' || msg.contains('password should be')) {
          return 'Kata sandi terlalu lemah (minimal 6 karakter).';
        }
        if (code == 'over_request_rate_limit' ||
            code == 'over_email_send_rate_limit' ||
            status == 429) {
          return 'Terlalu banyak percobaan. Tunggu sebentar.';
        }
      }
      if (status == 401) return 'Sesi berakhir. Silakan masuk ulang.';
      if (status == 429) return 'Terlalu banyak percobaan. Tunggu sebentar.';
      if (status != null && status >= 500) {
        return 'Server sedang gangguan. Coba lagi nanti.';
      }
      return 'Permintaan gagal. Periksa data lalu coba lagi.';
    case DioExceptionType.badCertificate:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.unknown:
      return 'Tidak dapat terhubung ke server. Cek internet Anda.';
  }
}
