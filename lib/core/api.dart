import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kesalahan dari server dalam bahasa pengguna. [fields] berisi pesan per isian (respons 422).
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.fields = const {}});
  final String message;
  final int? status;
  final Map<String, String> fields;

  String? field(String key) => fields[key];

  @override
  String toString() => message;

  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      final res = e.response;
      final data = res?.data;
      if (res == null) {
        return ApiException('Tidak bisa terhubung ke server. Periksa koneksi internet dan alamat server, lalu coba lagi.');
      }
      final fields = <String, String>{};
      if (data is Map && data['errors'] is Map) {
        (data['errors'] as Map).forEach((k, v) {
          if (v is List && v.isNotEmpty) fields[k.toString().split('.').first] = v.first.toString();
        });
      }
      final msg = fields.values.firstOrNull ??
          (data is Map && data['message'] is String ? data['message'] as String : null) ??
          switch (res.statusCode) {
            401 => 'Sesi berakhir. Masuk lagi untuk melanjutkan.',
            404 => 'Data tidak ditemukan. Mungkin sudah dihapus.',
            _ => 'Server sedang bermasalah (kode ${res.statusCode}). Coba lagi sebentar lagi.',
          };
      return ApiException(msg, status: res.statusCode, fields: fields);
    }
    return ApiException(e.toString());
  }
}

class Storage {
  static const _s = FlutterSecureStorage();
  static Future<String?> token() => _s.read(key: 'token');
  static Future<void> setToken(String? t) => t == null ? _s.delete(key: 'token') : _s.write(key: 'token', value: t);
  static Future<String?> baseUrl() => _s.read(key: 'base_url');
  static Future<void> setBaseUrl(String u) => _s.write(key: 'base_url', value: u);
}

/// Klien API. Token dan alamat server diatur oleh [Session].
class Api {
  Api() : dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Accept': 'application/json'},
        )) {
    dio.interceptors.add(InterceptorsWrapper(onError: (e, h) {
      if (e.response?.statusCode == 401 && onUnauthorized != null) onUnauthorized!();
      h.next(e);
    }));
  }

  final Dio dio;
  void Function()? onUnauthorized;

  void configure({required String baseUrl, String? token}) {
    var b = baseUrl.trim();
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    dio.options.baseUrl = '$b/api/v1';
    if (token == null) {
      dio.options.headers.remove('Authorization');
    } else {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  Future<Map<String, dynamic>> _wrap(Future<Response> f) async {
    try {
      final r = await f;
      return (r.data as Map).cast<String, dynamic>();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<Map<String, dynamic>> get(String path, [Map<String, dynamic>? q]) =>
      _wrap(dio.get(path, queryParameters: q?..removeWhere((k, v) => v == null || v == '')));
  Future<Map<String, dynamic>> post(String path, [Object? data]) => _wrap(dio.post(path, data: data));
  Future<Map<String, dynamic>> put(String path, [Object? data]) => _wrap(dio.put(path, data: data));
  Future<Map<String, dynamic>> delete(String path) => _wrap(dio.delete(path));
}

final apiProvider = Provider<Api>((ref) => Api());
