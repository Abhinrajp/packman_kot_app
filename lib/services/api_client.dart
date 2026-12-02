import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:packman_kot_app/constants.dart';
import 'package:packman_kot_app/services/error_handling.dart';
import 'package:packman_kot_app/services/session_service.dart';

class ApiRequestContext {
  ApiRequestContext({
    required this.method,
    required this.uri,
    required this.headers,
    this.body,
    this.requiresAuth = true,
    this.includeClientDb = true,
  });

  final String method;
  final Uri uri;
  final Map<String, String> headers;
  final Object? body;
  final bool requiresAuth;
  final bool includeClientDb;
}

abstract class ApiInterceptor {
  FutureOr<ApiRequestContext> onRequest(ApiRequestContext request) => request;
  FutureOr<http.Response> onResponse(
    ApiRequestContext request,
    http.Response response,
  ) =>
      response;
  FutureOr<void> onError(ApiRequestContext request, Object error) {}
}

class AuthHeaderInterceptor extends ApiInterceptor {
  AuthHeaderInterceptor(this._sessionService);

  final ISessionService _sessionService;

  @override
  ApiRequestContext onRequest(ApiRequestContext request) {
    final headers = Map<String, String>.from(request.headers);
    headers.putIfAbsent('accept', () => '*/*');

    if (request.includeClientDb) {
      headers.putIfAbsent('clientDb', () => _sessionService.tenantId);
    }

    if (request.requiresAuth) {
      final token = _sessionService.accessToken;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    if (request.body != null) {
      headers.putIfAbsent('Content-Type', () => 'application/json');
    }

    return ApiRequestContext(
      method: request.method,
      uri: request.uri,
      headers: headers,
      body: request.body,
      requiresAuth: request.requiresAuth,
      includeClientDb: request.includeClientDb,
    );
  }
}

class LoggingInterceptor extends ApiInterceptor {
  @override
  ApiRequestContext onRequest(ApiRequestContext request) {
    if (kDebugMode) {
      dev.log('[API →] ${request.method} ${request.uri}', name: 'ApiClient');
    }
    return request;
  }

  @override
  http.Response onResponse(ApiRequestContext request, http.Response response) {
    if (kDebugMode) {
      dev.log(
        '[API ←] ${response.statusCode} ${request.method} ${request.uri}',
        name: 'ApiClient',
      );
    }
    return response;
  }

  @override
  void onError(ApiRequestContext request, Object error) {
    if (kDebugMode) {
      dev.log(
        '[API ✕] ${request.method} ${request.uri} :: $error',
        name: 'ApiClient',
      );
    }
  }
}

abstract class IApiClient {
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool includeClientDb = true,
  });

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool includeClientDb = true,
  });
}

@LazySingleton(as: IApiClient)
class ApiClient implements IApiClient {
  ApiClient(
    ISessionService sessionService,
    this._errorHandling,
  )   : _httpClient = http.Client(),
        _timeout = const Duration(seconds: 25),
        _interceptors = [
          AuthHeaderInterceptor(sessionService),
          LoggingInterceptor(),
        ];

  ApiClient.custom(
    ISessionService sessionService,
    this._errorHandling, {
    required http.Client httpClient,
    Duration timeout = const Duration(seconds: 25),
  })  : _httpClient = httpClient,
        _timeout = timeout,
        _interceptors = [
          AuthHeaderInterceptor(sessionService),
          LoggingInterceptor(),
        ];

  final IErrorHandling _errorHandling;
  final http.Client _httpClient;
  final Duration _timeout;
  final List<ApiInterceptor> _interceptors;

  Uri _buildUri(String path, Map<String, String>? queryParameters) {
    final fullUrl = path.startsWith('http') ? path : '$BASE_URL$path';
    final parsed = Uri.parse(fullUrl);
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(
      queryParameters: {
        ...parsed.queryParameters,
        ...queryParameters,
      },
    );
  }

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool includeClientDb = true,
  }) async {
    var context = ApiRequestContext(
      method: 'GET',
      uri: _buildUri(path, queryParameters),
      headers: headers ?? <String, String>{},
      requiresAuth: requiresAuth,
      includeClientDb: includeClientDb,
    );

    try {
      for (final interceptor in _interceptors) {
        context = await interceptor.onRequest(context);
      }

      var response = await _httpClient
          .get(context.uri, headers: context.headers)
          .timeout(_timeout);

      for (final interceptor in _interceptors) {
        response = await interceptor.onResponse(context, response);
      }

      return _parseJsonResponse(response);
    } catch (err) {
      for (final interceptor in _interceptors) {
        await interceptor.onError(context, err);
      }
      throw _errorHandling.requestError(err);
    }
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    bool includeClientDb = true,
  }) async {
    final encodedBody = jsonEncode(body);
    var context = ApiRequestContext(
      method: 'POST',
      uri: _buildUri(path, queryParameters),
      headers: headers ?? <String, String>{},
      body: encodedBody,
      requiresAuth: requiresAuth,
      includeClientDb: includeClientDb,
    );

    try {
      for (final interceptor in _interceptors) {
        context = await interceptor.onRequest(context);
      }

      var response = await _httpClient
          .post(
            context.uri,
            headers: context.headers,
            body: context.body,
          )
          .timeout(_timeout);

      for (final interceptor in _interceptors) {
        response = await interceptor.onResponse(context, response);
      }

      return _parseJsonResponse(response);
    } catch (err) {
      for (final interceptor in _interceptors) {
        await interceptor.onError(context, err);
      }
      throw _errorHandling.requestError(err);
    }
  }

  Map<String, dynamic> _parseJsonResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _errorHandling.responseError(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return <String, dynamic>{
        'isSuccess': true,
        'status': response.statusCode,
        'message': 'Success',
      };
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return <String, dynamic>{
      'isSuccess': true,
      'status': response.statusCode,
      'data': decoded,
    };
  }
}
