import 'package:changelog_kit_flutter/changelog_kit_flutter.dart';

Future<void> main() async {
  final changelogKit = ChangeLogKit(
    endpoint: "https://api.mockaron.com/mock/r977y0y7q6/changelog/latest",
  );

  changelogKit.startListening();

  changelogKit.changeLogStream.listen(
    (changeLog) {
      print(changeLog);
    },
  );
}
