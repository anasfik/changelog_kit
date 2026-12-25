import 'package:changelog_kit_dart/changelog_kit_dart.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    print('Usage: dart run example/example.dart https://your-host/latest');
    return;
  }
  final changelogKit = ChangeLogKit(endpoint: args.single);
  final subscription = changelogKit.changeLogStream.listen(
    (changeLog) => print('${changeLog.version}: ${changeLog.content}'),
  );
  try {
    await changelogKit.startListening();
  } finally {
    await changelogKit.dispose();
    await subscription.cancel();
  }
}
