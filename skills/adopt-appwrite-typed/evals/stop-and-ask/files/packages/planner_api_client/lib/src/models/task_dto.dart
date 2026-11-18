import 'package:planner_api_client/src/models/project_dto.dart';

/// A row of the `tasks` table.
///
/// Columns, as far as the app knows them:
/// - `title` — string, required
/// - `isDone` — boolean, false when missing
/// - `priority` — `low`, `normal` or `high`
/// - `dueAt` — datetime, optional
/// - `assigneeId` — the account id of the member who does the task
/// - `project` — relationship to `projects`, optional: an inbox task has none
class TaskDto {
  const TaskDto({
    required this.id,
    required this.title,
    required this.isDone,
    required this.priority,
    required this.assigneeId,
    this.dueAt,
    this.project,
  });

  factory TaskDto.fromJson(Map<String, dynamic> json) => TaskDto(
    id: json[r'$id'] as String,
    title: json['title'] as String,
    isDone: json['isDone'] as bool? ?? false,
    priority: json['priority'] as String? ?? 'normal',
    assigneeId: json['assigneeId'] as String,
    dueAt: switch (json['dueAt']) {
      final String value => DateTime.parse(value),
      _ => null,
    },
    project: switch (json['project']) {
      final Map<String, dynamic> row => ProjectDto.fromJson(row),
      _ => null,
    },
  );

  final String id;
  final String title;
  final bool isDone;
  final String priority;
  final String assigneeId;
  final DateTime? dueAt;
  final ProjectDto? project;
}
