// lib/core/network/dio_retry_interceptor.dart
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:talker_flutter/talker_flutter.dart';

class DioRetryInterceptor extends Interceptor {
  final Dio dio;
  final Talker talker;
  final int maxRetries;
  final Duration baseDelay;

  DioRetryInterceptor({
    required this.dio,
    required this.talker,
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 500),
  });

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final requestOptions = err.requestOptions;

    // Skip retry when disabled, already inside a retry loop, or for non-idempotent writes
    // (unless an Idempotency-Key is attached).
    final disableRetry = requestOptions.extra['disable_retry'] as bool? ?? false;
    final isRetryAttempt = requestOptions.extra['is_retry_attempt'] as bool? ?? false;
    final method = requestOptions.method.toUpperCase();
    final isIdempotentMethod = method == 'GET' || method == 'HEAD' || method == 'OPTIONS';
    final hasIdempotencyKey =
        requestOptions.headers['Idempotency-Key'] != null ||
        requestOptions.headers['X-Idempotency-Key'] != null;
    final allowRetry = isIdempotentMethod || hasIdempotencyKey;

    if (disableRetry || isRetryAttempt || !allowRetry || !_shouldRetry(err)) {
      return handler.next(err);
    }

    DioException lastError = err;
    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      final delay = baseDelay * pow(2, attempt - 1);
      requestOptions.headers['X-Retry-Count'] = attempt;
      requestOptions.extra['is_retry_attempt'] = true;

      talker.warning(
        'Retrying request [${requestOptions.method}] ${requestOptions.path} '
        '($attempt/$maxRetries) in ${delay.inMilliseconds}ms due to error: ${lastError.message ?? lastError.type.name}',
      );

      await Future.delayed(delay);

      try {
        final response = await dio.fetch(requestOptions);
        return handler.resolve(response);
      } on DioException catch (retryErr) {
        lastError = retryErr;
        if (!_shouldRetry(retryErr)) {
          return handler.next(retryErr);
        }
      }
    }

    return handler.next(lastError);
  }

  bool _shouldRetry(DioException err) {
    // Retry on connection timeout, send/receive timeouts, or bad gateways / server outages
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }

    if (err.response != null) {
      final statusCode = err.response!.statusCode;
      if (statusCode == 502 || statusCode == 503 || statusCode == 504) {
        return true;
      }
    }

    return false;
  }
}
