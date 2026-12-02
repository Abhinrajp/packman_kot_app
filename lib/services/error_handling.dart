import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:injectable/injectable.dart';

class AppException implements Exception {
  const AppException(
    this.message, {
    this.statusCode,
    this.details,
  });

  final String message;
  final int? statusCode;
  final String? details;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

abstract class IErrorHandling {
  AppException responseError({int? statusCode, String? body, String? fallback});
  AppException internalServerError([String? message]);
  AppException requestError(Object error);
}

@LazySingleton(as: IErrorHandling)
class ErrorHandling implements IErrorHandling {
  @override
  AppException responseError({
    int? statusCode,
    String? body,
    String? fallback,
  }) {
    final extracted = _extractErrorMessage(body);
    if (statusCode == 401) {
      return AppException(
        extracted ?? 'Session expired or invalid credentials. Please log in again.',
        statusCode: 401,
        details: body,
      );
    }
    if (statusCode == 403) {
      return AppException(
        extracted ?? 'You do not have permission to perform this action.',
        statusCode: 403,
        details: body,
      );
    }
    if (statusCode == 404) {
      return AppException(
        extracted ?? 'Requested resource was not found.',
        statusCode: 404,
        details: body,
      );
    }
    if (statusCode != null && statusCode >= 500) {
      return internalServerError(extracted);
    }
    return AppException(
      extracted ?? fallback ?? 'Request failed (HTTP ${statusCode ?? 'unknown'}).',
      statusCode: statusCode,
      details: body,
    );
  }

  @override
  AppException internalServerError([String? message]) {
    return AppException(
      message ?? 'Server error occurred. Please try again shortly.',
      statusCode: 500,
    );
  }

  @override
  AppException requestError(Object error) {
    if (error is AppException) return error;
    if (error is SocketException) {
      return const AppException(
        'Unable to connect to the POS server. Check your network connection.',
      );
    }
    if (error is TimeoutException) {
      return const AppException(
        'The POS server took too long to respond. Please try again.',
      );
    }
    if (error is FormatException) {
      return const AppException(
        'Received an unexpected response format from the server.',
      );
    }
    return AppException(
      error.toString().replaceFirst('Exception: ', ''),
    );
  }

  String? _extractErrorMessage(String? body) {
    if (body == null || body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message']?.toString().trim();
        if (message != null && message.isNotEmpty) return message;
        final title = decoded['title']?.toString().trim();
        final errors = decoded['errors'];
        if (errors is List && errors.isNotEmpty) {
          return errors.map((e) => e.toString()).join(', ');
        }
        if (errors is Map && errors.isNotEmpty) {
          final firstValue = errors.values.first;
          if (firstValue is List && firstValue.isNotEmpty) {
            return firstValue.first.toString();
          }
          return firstValue.toString();
        }
        if (title != null && title.isNotEmpty) return title;
      }
    } catch (_) {
      if (body.length < 180) return body.trim();
    }
    return null;
  }
}
