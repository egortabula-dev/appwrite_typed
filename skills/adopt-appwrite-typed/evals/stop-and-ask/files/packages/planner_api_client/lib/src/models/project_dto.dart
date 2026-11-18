/// A row of the `projects` table.
///
/// Columns, as they were set up in the console:
/// - `name` — string, required
/// - `color` — string like `#ff8800`, required
/// - `isArchived` — boolean, false when missing
class ProjectDto {
  const ProjectDto({
    required this.id,
    required this.name,
    required this.color,
    required this.isArchived,
  });

  factory ProjectDto.fromJson(Map<String, dynamic> json) => ProjectDto(
    id: json[r'$id'] as String,
    name: json['name'] as String,
    color: json['color'] as String,
    isArchived: json['isArchived'] as bool? ?? false,
  );

  final String id;
  final String name;
  final String color;
  final bool isArchived;
}
