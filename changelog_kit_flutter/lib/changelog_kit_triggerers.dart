import 'package:changelog_kit_dart/model/changelog_response.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

Future<void> showChangeLogAlert(
  BuildContext context, {
  required ChangeLogResponse changeLog,
  bool enableMarkdownParser = false,
}) async {
  return showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        content: enableMarkdownParser
            ? Markdown(
                data: changeLog.content,
                shrinkWrap: true,
              )
            : Text(
                changeLog.content,
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
}

Future<void> showChangeLogBottomSheet(
  BuildContext context, {
  required ChangeLogResponse changeLog,
  bool enableMarkdownParser = false,
}) async {
  return showModalBottomSheet(
    context: context,
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: enableMarkdownParser
            ? Markdown(data: changeLog.content)
            : Text(changeLog.content),
      );
    },
  );
}

void onCustomChangeLog(ChangeLogResponse changeLog) {
  // Custom logic for handling change log
  // This could be a callback or any other custom implementation
  print('Custom Change Log: ${changeLog.content}');
}
