import 'package:dio/dio.dart';

sealed class AppError implements Exception {
  const AppError();

  factory AppError.fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkError(
            message: 'Connection timed out. Check your internet connection.');
      case DioExceptionType.connectionError:
        return const NetworkError(
            message:
                'Unable to connect. Please check your internet connection.');
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        final responseData = e.response?.data;
        final serverMessage = _extractMessage(responseData);

        if (status == 401) {
          return const AuthError(message: 'Session expired. Please log in again.');
        } else if (status == 403) {
          return const AuthError(
              message: 'You do not have permission to perform this action.');
        } else if (status == 404) {
          return NotFoundError(
              message: serverMessage ?? 'The requested resource was not found.');
        } else if (status == 422 || status == 400) {
          final fields = _extractValidationFields(responseData);
          return ValidationError(
            message: serverMessage ?? 'Validation failed. Check your inputs.',
            fields: fields,
          );
        } else if (status >= 500) {
          return ServerError(
            statusCode: status,
            message:
                serverMessage ?? 'Server error occurred. Please try again.',
          );
        } else {
          return ServerError(
            statusCode: status,
            message: serverMessage ?? 'An unexpected error occurred.',
          );
        }
      case DioExceptionType.cancel:
        return const UnknownError(message: 'Request was cancelled.');
      case DioExceptionType.badCertificate:
        return const NetworkError(message: 'SSL certificate error.');
      case DioExceptionType.unknown:
      default:
        if (e.message?.contains('SocketException') ?? false) {
          return const NetworkError(
              message: 'No internet connection. Please try again.');
        }
        return UnknownError(message: e.message ?? 'An unknown error occurred.');
    }
  }

  static String? _extractMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data['message'] as String? ??
          data['error'] as String? ??
          data['detail'] as String?;
    }
    return null;
  }

  static Map<String, String>? _extractValidationFields(dynamic data) {
    if (data is Map<String, dynamic>) {
      final errors = data['errors'];
      if (errors is Map<String, dynamic>) {
        return errors.map(
          (key, value) => MapEntry(
            key,
            value is List ? (value.first as String? ?? '') : value.toString(),
          ),
        );
      }
    }
    return null;
  }

  String get userMessage;
}

final class NetworkError extends AppError {
  const NetworkError({this.message});
  final String? message;

  @override
  String get userMessage =>
      message ?? 'Network error. Please check your connection.';
}

final class ServerError extends AppError {
  const ServerError({required this.statusCode, this.message});
  final int statusCode;
  final String? message;

  @override
  String get userMessage => message ?? 'Server error ($statusCode). Please try again later.';
}

final class AuthError extends AppError {
  const AuthError({this.message});
  final String? message;

  @override
  String get userMessage => message ?? 'Authentication failed. Please log in again.';
}

final class NotFoundError extends AppError {
  const NotFoundError({this.message});
  final String? message;

  @override
  String get userMessage => message ?? 'Resource not found.';
}

final class ValidationError extends AppError {
  const ValidationError({this.message, this.fields});
  final String? message;
  final Map<String, String>? fields;

  @override
  String get userMessage {
    if (fields != null && fields!.isNotEmpty) {
      return fields!.values.first;
    }
    return message ?? 'Please check your inputs and try again.';
  }
}

final class UnknownError extends AppError {
  const UnknownError({this.message});
  final String? message;

  @override
  String get userMessage => message ?? 'An unexpected error occurred. Please try again.';
}
