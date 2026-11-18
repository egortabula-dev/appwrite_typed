import 'package:equatable/equatable.dart';

class Project extends Equatable {
  const Project({required this.id, required this.name, required this.color});

  final String id;
  final String name;

  /// `#rrggbb`.
  final String color;

  @override
  List<Object?> get props => [id, name, color];
}
