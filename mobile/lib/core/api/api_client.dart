import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../errors/app_error.dart';

class ApiClient {
  final String _baseUrl;
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  ApiClient({String? baseUrl})
      : _baseUrl = baseUrl ??
            (kIsWeb
                ? 'http://localhost:3000'
                : 'http://10.0.2.2:3000') {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(_AuthInterceptor(_dio, _storage));
  }

  // ── Auth ───────────────────────────────────────────────

  Future<Map<String, dynamic>> register(Map<String, dynamic> body) async {
    try {
      final res = await _dio.post('/auth/register', data: body);
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> login(
      String phoneNumber, String password) async {
    try {
      final res = await _dio.post('/auth/login', data: {
        'phoneNumber': phoneNumber,
        'password': password,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    try {
      final res = await _dio.post('/auth/refresh', data: {
        'refreshToken': refreshToken,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> getMe() async {
    try {
      final res = await _dio.get('/auth/me');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> updateProfile(
      Map<String, dynamic> body) async {
    try {
      final res = await _dio.patch('/auth/me/profile', data: body);
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> updatePhone(String phoneNumber) async {
    try {
      final res = await _dio.patch('/auth/me/phone', data: {
        'phoneNumber': phoneNumber,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final res = await _dio.patch('/auth/me/password', data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  // ── Account ────────────────────────────────────────────

  Future<Map<String, dynamic>> getMyAccount() async {
    try {
      final res = await _dio.get('/accounts/me');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  // ── Instruments ────────────────────────────────────────

  Future<List<dynamic>> getInstruments() async {
    try {
      final res = await _dio.get('/instruments');
      return res.data as List<dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> getInstrument(String symbol) async {
    try {
      final res = await _dio.get('/instruments/$symbol');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> getQuote(String symbol) async {
    try {
      final res = await _dio.get('/instruments/$symbol/quote');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> getOrderbook(String symbol) async {
    try {
      final res = await _dio.get('/instruments/$symbol/orderbook');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  // ── Orders ─────────────────────────────────────────────

  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> body) async {
    try {
      final res = await _dio.post('/orders', data: body);
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<List<dynamic>> getOrders({String? status}) async {
    try {
      final res = await _dio.get('/orders',
          queryParameters: status != null ? {'status': status} : null);
      return res.data as List<dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> getOrder(String orderId) async {
    try {
      final res = await _dio.get('/orders/$orderId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> cancelOrder(String orderId) async {
    try {
      final res = await _dio.delete('/orders/$orderId');
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  // ── Portfolio ──────────────────────────────────────────

  Future<List<dynamic>> getPositions() async {
    try {
      final res = await _dio.get('/portfolio/positions');
      return res.data as List<dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<List<dynamic>> getPortfolioTransactions() async {
    try {
      final res = await _dio.get('/portfolio/transactions');
      return res.data as List<dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  // ── Wallet ─────────────────────────────────────────────

  Future<List<dynamic>> getWallets() async {
    try {
      final res = await _dio.get('/wallets');
      return res.data as List<dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> mockDeposit({
    required int amount,
    String currency = 'XAF',
  }) async {
    try {
      final res = await _dio.post('/wallets/deposit/mock', data: {
        'amount': amount,
        'currency': currency,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> mockWithdraw({
    required int amount,
    String currency = 'XAF',
  }) async {
    try {
      final res = await _dio.post('/wallets/withdraw', data: {
        'amount': amount,
        'currency': currency,
      });
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }

  Future<List<dynamic>> getTransactions({int limit = 50}) async {
    try {
      final res = await _dio.get(
        '/wallets/transactions',
        queryParameters: {'limit': limit},
      );
      return res.data as List<dynamic>;
    } on DioException catch (e) {
      throw AppError.fromDioException(e);
    }
  }
}

// ── Auth Interceptor ───────────────────────────────────────────────────────

class _AuthInterceptor extends Interceptor {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  _AuthInterceptor(this._dio, this._storage);

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.path.contains('/auth/register') ||
        options.path.contains('/auth/login') ||
        options.path.contains('/auth/refresh')) {
      return handler.next(options);
    }

    final token = await _storage.read(key: 'access_token');
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 &&
        !err.requestOptions.path.contains('/auth/')) {
      try {
        final refreshToken = await _storage.read(key: 'refresh_token');
        if (refreshToken == null) return handler.next(err);

        final response = await Dio().post(
          '${err.requestOptions.baseUrl}/auth/refresh',
          data: {'refreshToken': refreshToken},
        );

        final newToken = response.data['token'];
        final newRefresh = response.data['refreshToken'];

        await _storage.write(key: 'access_token', value: newToken);
        await _storage.write(key: 'refresh_token', value: newRefresh);

        err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
        final retryResponse = await _dio.fetch(err.requestOptions);
        return handler.resolve(retryResponse);
      } catch (_) {
        await _storage.deleteAll();
        return handler.next(err);
      }
    }
    handler.next(err);
  }
}