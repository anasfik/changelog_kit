import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:changelog_kit_dart/model/changelog_response.dart';
import 'package:http/http.dart' as http;
import 'package:retry/retry.dart';
import 'package:tiny_storage/tiny_storage.dart';

class ChangeLogKit {
  var _endpoint = "https://api.example.com/changelog/latest";

  final String? endpoint;
  final String? cacheFilePath;
  final _changeLogStreamController = StreamController<ChangeLogResponse>();
  late final TinyStorage _cacheStorage;

  Stream<ChangeLogResponse> get changeLogStream =>
      _changeLogStreamController.stream.asBroadcastStream();

  ChangeLogKit({
    this.cacheFilePath,
    this.endpoint,
  }) {
    if (endpoint != null) {
      _endpoint = endpoint!;

      TinyStorage.init('change_log_source.json', path: cacheFilePath ?? './tmp')
          .then(
        (storage) {
          _cacheStorage = storage;
        },
      );
    }
  }

  Future<void> dispose() async {
    await _changeLogStreamController.close();
  }

  Future<void> startListening() async {
    try {
      final changeLog = await retry(
        () => _getAndHandleChangeLog(),
        retryIf: (e) => true,
      );

      await _triggerListenerIfNotAlreadyDone(changeLog);
    } catch (e) {
      dev.log(
        'Failed to fetch changelog: $e',
      );
    }
  }

  Future<ChangeLogResponse> _getAndHandleChangeLog() async {
    try {
      final uri = Uri.parse(_endpoint);

      final response = await http.get(uri);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = response.body;
        final asMap = jsonDecode(body) as Map<String, dynamic>;

        final changeLog = ChangeLogResponse.fromJson(asMap);

        return changeLog;
      } else {
        throw Exception(
          'Failed to load changelog: ${response.statusCode} ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      dev.log(e.toString());
      rethrow;
    }
  }

  Future<void> _triggerListenerIfNotAlreadyDone(
    ChangeLogResponse changeLog,
  ) async {
    final alreadySeenChangeLogVersion = _getLastSeenVersion();

    final changeLogVersion = changeLog.version;

    if (alreadySeenChangeLogVersion == null ||
        alreadySeenChangeLogVersion != changeLogVersion) {
      _setLastSeenVersion(changeLogVersion);

      _changeLogStreamController.sink.add(changeLog);
    } else {
      dev.log(
        "Changelog version $changeLogVersion already seen, not triggering listener.",
      );
    }
  }

  String? _getLastSeenVersion() {
    final lastSeenVersion = _cacheStorage.get("change_log_seen_version");

    return lastSeenVersion as String?;
  }

  void _setLastSeenVersion(String version) {
    final previous = _getLastSeenVersion();

    _cacheStorage.set("change_log_seen_version", version);

    final previousVersionsList = {
      ...(_cacheStorage.get("change_log_seen_versions_list") as List?)
              ?.cast<String>() ??
          [],
      previous,
    }.nonNulls.toList();

    _cacheStorage.set(
      "change_log_seen_versions_list",
      previousVersionsList,
    );
  }
}
