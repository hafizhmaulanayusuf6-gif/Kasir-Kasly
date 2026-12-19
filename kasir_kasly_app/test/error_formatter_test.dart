import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_kasly_app/core/utils/error_formatter.dart';

DioException _dioBadResponse(int status, Object? data) => DioException(
      requestOptions: RequestOptions(path: '/auth/v1/signup'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/auth/v1/signup'),
        statusCode: status,
        data: data,
      ),
    );

void main() {
  test('friendlyErrorMessage translates Supabase auth errors clearly', () {
    expect(
      friendlyErrorMessage(
        _dioBadResponse(400, {'error_code': 'email_provider_disabled'}),
      ),
      'Login/daftar email sedang dimatikan di server.',
    );
    expect(
      friendlyErrorMessage(
        _dioBadResponse(400, {'error_code': 'invalid_credentials'}),
      ),
      'Email atau kata sandi salah.',
    );
    expect(
      friendlyErrorMessage(
        _dioBadResponse(422, {'error_code': 'user_already_exists'}),
      ),
      'Email sudah terdaftar. Silakan masuk.',
    );
    expect(
      friendlyErrorMessage(
        _dioBadResponse(429, {}),
      ),
      'Terlalu banyak percobaan. Tunggu sebentar.',
    );
  });

  test('friendlyErrorMessage handles network errors and never leaks Dio prose', () {
    final msg = friendlyErrorMessage(
      DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionTimeout,
      ),
    );
    expect(msg, 'Koneksi internet bermasalah. Coba lagi.');
    expect(msg, isNot(contains('DioException')));
  });
}
