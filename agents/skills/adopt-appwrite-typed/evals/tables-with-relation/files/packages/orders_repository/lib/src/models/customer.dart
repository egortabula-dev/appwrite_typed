import 'package:equatable/equatable.dart';

class Customer extends Equatable {
  const Customer({required this.id, required this.name, this.email});

  final String id;
  final String name;
  final String? email;

  @override
  List<Object?> get props => [id, name, email];
}
