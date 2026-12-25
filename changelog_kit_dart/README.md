# Changelog Kit for Dart

Development-stage package for fetching the latest release note and emitting it once per last-seen version, using on-device JSON storage. It is native Dart code; no Flutter SDK is required to run the core. It is not published and the repository license is still pending.

## Development and example

From this directory:

```sh
dart pub get
dart analyze --fatal-infos
dart test
dart run example/example.dart https://your-host.example/latest
```

The configured HTTP(S) endpoint should return one JSON object:

```json
{
  "version": "1.0.1",
  "date": "2026-12-25T12:00:00Z",
  "content": "What's new"
}
```

```dart
import 'package:changelog_kit_dart/changelog_kit_dart.dart';

Future<void> main() async {
  final kit = ChangeLogKit(
    endpoint: 'https://your-host.example/latest',
    cacheFilePath: './app-cache',
  );
  final subscription = kit.changeLogStream.listen(
    (note) => print(note.content),
  );
  try {
    await kit.startListening();
  } finally {
    await kit.dispose();
    await subscription.cancel();
  }
}
```

The old `changelog_kit_flutter.dart` import inside the Dart package remains a compatibility entry point. Subscribe before checking. Each call checks once, concurrent calls share work, and transient transport/server failures retry up to three attempts with bounded request duration. Invalid endpoint/JSON and unsuccessful non-server HTTP responses do not retry. Fetch, parsing, and cache initialization errors are logged without endpoint/content and no event is emitted; a later check can retry. Cache writes are best-effort: write errors are logged and the event may be shown again after restarting. Call `dispose()` when finished. A caller-supplied HTTP client remains caller-owned.

The last version is saved to `change_log_source.json` under the supplied cache directory (default `./tmp`). Use a dedicated directory and one kit instance per endpoint. Version comparison is string equality with the last seen version, not semantic-version ordering or installed-app-version matching. This does not guarantee exactly-once user acknowledgement or concurrent-process synchronization.

Local storage uses tiny_storage 1.x. Native Dart is tested; Flutter widget behavior and web storage are not verified. The repository license remains a release blocker.
