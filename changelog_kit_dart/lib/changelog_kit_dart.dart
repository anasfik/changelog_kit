import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:http/http.dart' as http;
import 'package:retry/retry.dart';
import 'package:tiny_storage/tiny_storage.dart';

import 'model/changelog_response.dart';

export 'model/changelog_response.dart';

/// Fetches the latest release notes on demand and emits unseen versions.
///
/// Subscribe before calling [startListening]. Each check is a one-shot HTTP
/// request (with bounded transient retries), not a polling loop. Provide a
/// separate cache directory for each independent endpoint.
class ChangeLogKit {
  final String? endpoint;
  final String? cacheFilePath;
  final http.Client _client;
  final bool _ownsClient;
  final Duration requestTimeout;
  final _controller = StreamController<ChangeLogResponse>.broadcast();

  TinyStorage? _storage;
  Future<void>? _active;
  Future<void>? _disposal;
  bool _disposed = false;

  /// A single broadcast stream, shared by all listeners.
  Stream<ChangeLogResponse> get changeLogStream => _controller.stream;

  /// [client] is optional; caller-supplied clients are not closed by the kit.
  ChangeLogKit({
    this.cacheFilePath,
    this.endpoint,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 10),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null;

  /// Releases storage and the stream. Safe to call more than once.
  Future<void> dispose() => _disposal ??= _dispose();

  Future<void> _dispose() async {
    _disposed = true;
    if (_ownsClient) _client.close();
    try {
      await _active;
      await _storage?.dispose();
    } finally {
      await _controller.close();
    }
  }

  /// Checks the configured endpoint and emits if the returned version differs
  /// from the last seen version.
  ///
  /// Concurrent calls share the same check. Without listeners, a response is
  /// not marked as seen. Fetch, configuration, or storage errors are logged
  /// without endpoint contents; they can be retried with a later check.
  Future<void> startListening() {
    if (_disposed) return Future.value();
    return _active ??= _check().whenComplete(() => _active = null);
  }

  Future<void> _check() async {
    try {
      final uri = Uri.tryParse(endpoint ?? '');
      if (uri == null ||
          !uri.hasAuthority ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        throw const FormatException('An HTTP(S) endpoint is required.');
      }
      final storage = _storage ??= await TinyStorage.init(
        'change_log_source.json',
        path: cacheFilePath ?? './tmp',
        errorCallback: (error) => dev.log(
          'Changelog cache write failed (${error.runtimeType}).',
          name: 'ChangeLogKit',
        ),
      );
      if (_disposed) return;

      final changeLog = await const RetryOptions(maxAttempts: 3).retry(
        () {
          if (_disposed) throw StateError('ChangeLogKit is disposed.');
          return _fetch(uri);
        },
        retryIf: (e) =>
            !_disposed &&
            (e is TimeoutException ||
                e is http.ClientException ||
                e is _ServerError),
      );
      if (_disposed || !_controller.hasListener) return;

      final lastSeen = storage.get('change_log_seen_version') as String?;
      if (lastSeen == changeLog.version) return;

      final priorVersions = {
        ...(storage.get('change_log_seen_versions_list') as List? ?? [])
            .whereType<String>(),
        if (lastSeen != null) lastSeen,
      }.toList();
      storage.set('change_log_seen_version', changeLog.version);
      storage.set('change_log_seen_versions_list', priorVersions);
      await storage.waitUntilIdle();
      if (!_disposed && _controller.hasListener) {
        _controller.add(changeLog);
      }
    } catch (error) {
      dev.log(
        'Failed to check changelog (${error.runtimeType}).',
        name: 'ChangeLogKit',
      );
    }
  }

  Future<ChangeLogResponse> _fetch(Uri uri) async {
    final response = await _client.get(uri).timeout(requestTimeout);
    if (response.statusCode >= 500 && response.statusCode <= 599) {
      throw _ServerError(response.statusCode);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Changelog HTTP status ${response.statusCode}',
      );
    }
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected an object.');
    }
    return ChangeLogResponse.fromJson(json);
  }
}

class _ServerError implements Exception {
  final int statusCode;
  const _ServerError(this.statusCode);
}
