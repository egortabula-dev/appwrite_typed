import 'dart:convert';

import 'package:appwrite/models.dart' as models;

/// The account as the server returns it, cut down to what the app uses.
class UserDto {
  const UserDto({
    required this.id,
    required this.email,
    required this.name,
    this.labels = const [],
    this.prefs = const {},
  });

  factory UserDto.fromUser(models.User user) => UserDto(
    id: user.$id,
    email: user.email,
    name: user.name,
    labels: user.labels,
    prefs: user.prefs.data,
  );

  factory UserDto.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    return UserDto(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      labels: (json['labels'] as List<dynamic>).cast<String>(),
      prefs: json['prefs'] as Map<String, dynamic>,
    );
  }

  /// The label the server puts on the accounts with a paid subscription.
  static const premiumLabel = 'premium';

  final String id;
  final String email;
  final String name;
  final List<String> labels;

  /// `theme`: `light`, `dark` or `system`; `onboarded`: bool. Either may be
  /// missing.
  final Map<String, dynamic> prefs;

  bool get isPremium => labels.contains(premiumLabel);

  String toJson() => jsonEncode({
    'id': id,
    'email': email,
    'name': name,
    'labels': labels,
    'prefs': prefs,
  });
}
