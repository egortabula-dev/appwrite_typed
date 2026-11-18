import 'package:appwrite/models.dart' as models;

/// The account of a member of the team.
class MemberDto {
  const MemberDto({required this.id, required this.name, required this.email});

  factory MemberDto.fromUser(models.User user) =>
      MemberDto(id: user.$id, name: user.name, email: user.email);

  final String id;
  final String name;
  final String email;
}
