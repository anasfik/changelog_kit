import 'dart:io';

import 'package:changelog_kit_dart/changelog_kit_flutter.dart';
import 'package:changelog_kit_dart/model/changelog_response.dart';
import 'package:changelog_kit_flutter/changelog_kit_triggerers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

enum ChangeLogFlutterTriggerType {
  alert,
  bottomSheet,
  custom;
}

class ChangeLogFlutter extends StatelessWidget {
  const ChangeLogFlutter({
    super.key,
    required this.child,
    this.endpoint,
    this.triggerType = ChangeLogFlutterTriggerType.alert,
    this.customListener,
    this.enableMarkdownParser = false,
  });

  final ChangeLogFlutterTriggerType triggerType;

  final String? endpoint;
  final Widget? child;
  final bool enableMarkdownParser;
  final void Function(ChangeLogResponse changeLog)? customListener;

  static ChangeLogFlutter of(BuildContext context) {
    final ChangeLogFlutter? changeLogFlutter =
        context.findAncestorWidgetOfExactType<ChangeLogFlutter>();

    if (changeLogFlutter == null) {
      throw Exception(
        'ChangeLogFlutter not found in the widget tree. Please wrap your app with ChangeLogFlutter.',
      );
    }
    return changeLogFlutter;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: FutureBuilder<Directory>(
        future: getTemporaryDirectory(),
        builder: (context, snapshot) {
          final path = snapshot.data?.path;

          if (path == null || path.isEmpty) {
            return child ?? SizedBox.shrink();
          }

          return ChangeLogFlutterWithManualCacheFilePath(
            endpoint: endpoint,
            triggerType: triggerType,
            customListener: customListener,
            cacheFilePath: path,
            child: child,
            enableMarkdownParser: enableMarkdownParser,
          );
        },
      ),
    );
  }
}

class ChangeLogFlutterWithManualCacheFilePath extends StatefulWidget {
  const ChangeLogFlutterWithManualCacheFilePath({
    super.key,
    required this.child,
    required this.cacheFilePath,
    required this.enableMarkdownParser,
    required this.endpoint,
    required this.triggerType,
    required this.customListener,
  });

  final ChangeLogFlutterTriggerType triggerType;
  final String cacheFilePath;
  final String? endpoint;
  final Widget? child;
  final bool enableMarkdownParser;
  final void Function(ChangeLogResponse changeLog)? customListener;

  @override
  State<ChangeLogFlutterWithManualCacheFilePath> createState() =>
      _ChangeLogFlutterWithManualCacheFilePathState();
}

class _ChangeLogFlutterWithManualCacheFilePathState
    extends State<ChangeLogFlutterWithManualCacheFilePath> {
  Stream<ChangeLogResponse> get changeLogStream => changeLogKit.changeLogStream;

  late final ChangeLogKit changeLogKit;

  @override
  void initState() {
    changeLogKit = ChangeLogKit(
      endpoint: widget.endpoint,
      cacheFilePath: widget.cacheFilePath,
    )..startListening();

    _listenToChangeLogStream();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child ?? SizedBox.shrink();
  }

  void _listenToChangeLogStream() {
    switch (widget.triggerType) {
      case ChangeLogFlutterTriggerType.alert:
        changeLogStream.listen(
          (changeLog) {
            showChangeLogAlert(
              context,
              changeLog: changeLog,
              enableMarkdownParser: widget.enableMarkdownParser,
            );
          },
        );
        break;
      case ChangeLogFlutterTriggerType.bottomSheet:
        changeLogStream.listen(
          (changeLog) {
            showChangeLogBottomSheet(
              context,
              changeLog: changeLog,
              enableMarkdownParser: widget.enableMarkdownParser,
            );
          },
        );
        break;
      case ChangeLogFlutterTriggerType.custom:
        assert(
          widget.customListener != null,
          'Custom listener must be provided when using ChangeLogFlutterTriggerType.custom',
        );

        changeLogStream.listen((changeLog) {
          widget.customListener?.call(changeLog);
        });
        break;
    }
  }
}
