import 'package:dio/dio.dart';

class AppError implements Exception {
  final String code;
  final String message;
  final Map<String, dynamic>? details;
  final int? statusCode;

  const AppError({
    required this.code,
    required this.message,
    this.details,
    this.statusCode,
  });

  factory AppError.fromDioException(DioException exception) {
    if (exception.response?.data is Map<String, dynamic>) {
      final data = exception.response!.data as Map<String, dynamic>;
      if (data.containsKey('error') && data['error'] is Map<String, dynamic>) {
        final err = data['error'] as Map<String, dynamic>;
        return AppError(
          code: err['code'] as String? ?? 'UNKNOWN',
          message: err['message'] as String? ?? 'An error occurred',
          details: err['details'] as Map<String, dynamic>?,
          statusCode: exception.response?.statusCode,
        );
      }
    }

    // Network / timeout fallbacks
    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const AppError(
          code: 'TIMEOUT',
          message: 'Connection timed out. Please check your internet connection.',
        );
      case DioExceptionType.connectionError:
        return const AppError(
          code: 'CONNECTION_ERROR',
          message: 'Could not connect to the trading server.',
        );
      default:
        return AppError(
          code: 'NETWORK_ERROR',
          message: exception.message ?? 'A network error occurred.',
          statusCode: exception.response?.statusCode,
        );
    }
  }

  @override
  String toString() => message;
}
