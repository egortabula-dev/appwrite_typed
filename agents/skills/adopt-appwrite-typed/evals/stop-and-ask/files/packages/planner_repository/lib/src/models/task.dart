import 'package:equatable/equatable.dart';
import 'package:planner_repository/src/models/project.dart';

enum TaskPriority { low, normal, high }

class Task extends Equatable {
  const Task({
    required this.id,
    required this.title,
    required this.isDone,
    this.priority = TaskPriority.normal,
    this.dueAt,
    this.project,
  });

  final String id;
  final String title;
  final bool isDone;
  final TaskPriority priority;
  final DateTime? dueAt;

  /// `null` for a task of the inbox.
  final Project? project;

  @override
  List<Object?> get props => [id, title, isDone, priority, dueAt, project];
}
