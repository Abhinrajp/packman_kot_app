import 'package:packman_kot_app/app/app_utils.dart';

class ApiResponse<T> {
  ApiResponse({
    required this.isSuccess,
    required this.status,
    required this.message,
    this.data,
    this.errors = const [],
    this.correlationId,
    this.timestamp,
  });

  final bool isSuccess;
  final int status;
  final String message;
  final T? data;
  final List<String> errors;
  final String? correlationId;
  final String? timestamp;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic raw)? parser,
  ) {
    final rawErrors = json['errors'];
    final parsedErrors = <String>[];
    if (rawErrors is List) {
      for (final item in rawErrors) {
        if (item != null && item.toString().trim().isNotEmpty) {
          parsedErrors.add(item.toString());
        }
      }
    } else if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        parsedErrors.add('$key: $value');
      });
    }

    final status = AppUtils.parseInt(json['status'], 200);
    final isSuccess = json.containsKey('isSuccess')
        ? json['isSuccess'] == true
        : (status >= 200 && status < 300);

    return ApiResponse<T>(
      isSuccess: isSuccess,
      status: status,
      message: (json['message'] ?? json['title'] ?? '').toString(),
      data: parser != null && json.containsKey('data')
          ? parser(json['data'])
          : json['data'] as T?,
      errors: parsedErrors,
      correlationId: json['correlationId']?.toString(),
      timestamp: json['timestamp']?.toString(),
    );
  }
}
