import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A fake [HttpClientAdapter] that answers from scripted handlers.
///
/// Each test registers exact `(method, path)` handlers or one fallback.
/// Handlers return a [FakeReply] describing the status, JSON body and
/// headers. Calls are recorded so tests can assert the refresh ran once
/// or the bearer header was sent.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter();

  final Map<String, FakeHandler> _handlers = <String, FakeHandler>{};
  FakeHandler? _fallback;
  final List<RecordedCall> calls = <RecordedCall>[];

  /// Registers a handler for one method + path (path excludes base URL).
  void on(String method, String path, FakeHandler handler) {
    _handlers['${method.toUpperCase()} $path'] = handler;
  }

  /// Registers the answer for any unscripted request.
  // ignore: use_setters_to_change_properties
  void setFallback(FakeHandler handler) => _fallback = handler;

  /// How many times [method] + [path] was called.
  int count(String method, String path) {
    final String key = '${method.toUpperCase()} $path';
    return calls.where((RecordedCall call) => call.key == key).length;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(RecordedCall.fromOptions(options));
    final String key = '${options.method.toUpperCase()} ${options.path}';
    final FakeHandler? handler = _handlers[key] ?? _fallback;
    if (handler == null) {
      return FakeReply(
        statusCode: 404,
        json: <String, Object?>{
          'error': <String, Object?>{
            'code': 'not_found',
            'message': 'No fake handler for $key.',
            'request_id': 'fake-$key',
          },
        },
      ).toBody(options);
    }
    final FakeReply reply = await handler(options);
    return reply.toBody(options);
  }

  @override
  void close({bool force = false}) {}
}

/// A scripted answer: status, JSON body and response headers.
class FakeReply {
  const FakeReply({
    required this.statusCode,
    this.json = const <String, Object?>{},
    this.headers = const <String, List<String>>{},
  });

  final int statusCode;
  final Map<String, Object?> json;
  final Map<String, List<String>> headers;

  ResponseBody toBody(RequestOptions options) {
    final Map<String, List<String>> all = <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...headers,
    };
    return ResponseBody.fromString(
      jsonEncode(json),
      statusCode,
      headers: all,
      statusMessage: options.method,
    );
  }
}

/// One recorded request: method, path, headers and decoded JSON body.
class RecordedCall {
  RecordedCall({
    required this.key,
    required this.method,
    required this.path,
    required this.headers,
    required this.body,
  });

  factory RecordedCall.fromOptions(RequestOptions options) {
    Object? body = options.data;
    if (body is String && body.isNotEmpty) {
      try {
        body = jsonDecode(body);
      } catch (_) {
        // Keep the raw string when it is not JSON.
      }
    }
    return RecordedCall(
      key: '${options.method.toUpperCase()} ${options.path}',
      method: options.method.toUpperCase(),
      path: options.path,
      headers: Map<String, dynamic>.from(options.headers),
      body: body,
    );
  }

  final String key;
  final String method;
  final String path;
  final Map<String, dynamic> headers;
  final Object? body;

  /// The bearer token sent on this call, or null when absent.
  String? get bearer {
    final Object? value = headers['Authorization'];
    if (value is! String) return null;
    if (!value.startsWith('Bearer ')) return null;
    return value.substring('Bearer '.length);
  }
}

/// Answers one request. May inspect headers/body and count invocations.
typedef FakeHandler = FutureOr<FakeReply> Function(RequestOptions options);
