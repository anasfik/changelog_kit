import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:changelog_kit_dart/changelog_kit_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const endpoint = 'https://example.invalid/changelog';
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('changelog-kit-test-');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  http.Response notes(String version) => http.Response(
        jsonEncode({
          'version': version,
          'date': '2026-12-25T12:00:00Z',
          'content': 'Nouveautés – مرحبا 😀',
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  test(
      'first check initializes storage and broadcasts; concurrent checks share',
      () async {
    var requests = 0;
    final kit = ChangeLogKit(
      endpoint: endpoint,
      cacheFilePath: directory.path,
      client: MockClient((_) async {
        requests++;
        return notes('1.0.0');
      }),
    );
    final a = <ChangeLogResponse>[];
    final b = <ChangeLogResponse>[];
    final sa = kit.changeLogStream.listen(a.add);
    final sb = kit.changeLogStream.listen(b.add);
    final first = kit.startListening();
    final second = kit.startListening();
    expect(identical(first, second), isTrue);
    await first;
    await Future<void>.delayed(Duration.zero);
    expect(requests, 1);
    expect(a.single.version, '1.0.0');
    expect(a.single.content, 'Nouveautés – مرحبا 😀');
    expect(b, a);
    await kit.startListening();
    expect(requests, 2);
    expect(a, hasLength(1));
    await sa.cancel();
    await sb.cancel();
    await kit.dispose();
    await kit.dispose();
  });

  test('last seen survives restart; new version emits', () async {
    Future<List<String>> run(String version) async {
      final kit = ChangeLogKit(
        endpoint: endpoint,
        cacheFilePath: directory.path,
        client: MockClient((_) async => notes(version)),
      );
      final versions = <String>[];
      final sub =
          kit.changeLogStream.listen((event) => versions.add(event.version));
      await kit.startListening();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      await kit.dispose();
      return versions;
    }

    expect(await run('1.0.0'), ['1.0.0']);
    expect(await run('1.0.0'), isEmpty);
    expect(await run('1.0.1'), ['1.0.1']);
  });

  test('invalid endpoint does not fetch and later dispose is safe', () async {
    var requests = 0;
    final kit = ChangeLogKit(
      cacheFilePath: directory.path,
      client: MockClient((_) async {
        requests++;
        return notes('1.0.0');
      }),
    );
    await kit.startListening();
    await kit.dispose();
    expect(requests, 0);
  });

  test('malformed/4xx response is not retried or marked seen', () async {
    var requests = 0;
    final kit = ChangeLogKit(
      endpoint: endpoint,
      cacheFilePath: directory.path,
      client: MockClient((_) async {
        requests++;
        if (requests == 1) return http.Response('no', 404);
        if (requests == 2) return http.Response('not json', 200);
        return notes('1.0.0');
      }),
    );
    final seen = <ChangeLogResponse>[];
    final sub = kit.changeLogStream.listen(seen.add);
    await kit.startListening();
    expect(requests, 1);
    await kit.startListening();
    expect(requests, 2);
    expect(seen, isEmpty);
    await kit.startListening();
    await Future<void>.delayed(Duration.zero);
    expect(seen.single.version, '1.0.0');
    await sub.cancel();
    await kit.dispose();
  });

  test('server failures retry, then emit successful response', () async {
    var requests = 0;
    final kit = ChangeLogKit(
      endpoint: endpoint,
      cacheFilePath: directory.path,
      client: MockClient((_) async {
        requests++;
        if (requests < 3) return http.Response('temporary', 503);
        return notes('1.0.0');
      }),
    );
    final seen = <ChangeLogResponse>[];
    final sub = kit.changeLogStream.listen(seen.add);
    await kit.startListening();
    await Future<void>.delayed(Duration.zero);
    expect(requests, 3);
    expect(seen.single.version, '1.0.0');
    await sub.cancel();
    await kit.dispose();
  });

  test('no listeners does not mark version as seen', () async {
    final kit = ChangeLogKit(
      endpoint: endpoint,
      cacheFilePath: directory.path,
      client: MockClient((_) async => notes('1.0.0')),
    );
    await kit.startListening();
    final seen = <ChangeLogResponse>[];
    final sub = kit.changeLogStream.listen(seen.add);
    await kit.startListening();
    await Future<void>.delayed(Duration.zero);
    expect(seen.single.version, '1.0.0');
    await sub.cancel();
    await kit.dispose();
  });

  test('dispose during request suppresses event and repeat check', () async {
    final pending = Completer<http.Response>();
    final requested = Completer<void>();
    final kit = ChangeLogKit(
      endpoint: endpoint,
      cacheFilePath: directory.path,
      client: MockClient((_) {
        requested.complete();
        return pending.future;
      }),
    );
    final seen = <ChangeLogResponse>[];
    final sub = kit.changeLogStream.listen(seen.add);
    final check = kit.startListening();
    await requested.future;
    final disposal = kit.dispose();
    pending.complete(notes('1.0.0'));
    await check;
    await disposal;
    await kit.startListening();
    expect(seen, isEmpty);
    await sub.cancel();
  });
}
