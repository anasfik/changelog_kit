import 'package:equatable/equatable.dart';

final class ChangeLogResponse extends Equatable {
  final String version;
  final DateTime date;
  final String content;

  const ChangeLogResponse({
    required this.version,
    required this.content,
    required this.date,
  });

  factory ChangeLogResponse.fromJson(Map<String, dynamic> json) {
    return ChangeLogResponse(
      version: json['version'] as String,
      date: DateTime.parse(json['date'] as String),
      content: json['content'] as String,
    );
  }

  @override
  List<Object?> get props => [
        version,
        date,
        content,
      ];
}
