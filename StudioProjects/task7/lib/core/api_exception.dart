import 'package:dio/dio.dart';

/// An error with a message that is safe to show to the user.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  factory ApiException.fromDio(DioException e) {
    // 1) The server explains itself: errors[0].detail
    final data = e.response?.data;
    if (data is Map && data['errors'] is List && (data['errors'] as List).isNotEmpty) {
      final first = (data['errors'] as List).first;
      if (first is Map && first['detail'] != null) {
        return ApiException(first['detail'].toString());
      }
    }

    // 2) Clear messages for known status codes
    final code = e.response?.statusCode;
    if (code == 400) return ApiException('Bad request. Check the parameters you sent.');
    if (code == 406) {
      return ApiException('Not acceptable. The server does not support the requested format (Accept header).');
    }
    if (code != null && code >= 500) {
      return ApiException('Server error. Please try again later.');
    }

    // 3) Network problems
    switch (e.type) {
      case DioExceptionType.connectionError:
        return ApiException('No internet connection.');
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('The connection timed out. Please try again.');
      default:
        return ApiException('Something went wrong. Please try again.');
    }
  }

  @override
  String toString() => message;
}