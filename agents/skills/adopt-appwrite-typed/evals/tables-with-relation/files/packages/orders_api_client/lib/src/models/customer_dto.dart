/// A row of the `customers` table.
class CustomerDto {
  const CustomerDto({required this.id, required this.name, this.email});

  factory CustomerDto.fromJson(Map<String, dynamic> json) {
    return CustomerDto(
      id: json[r'$id'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
    );
  }

  final String id;
  final String name;
  final String? email;
}
